using Microsoft.Data.SqlClient;
using System.Data;
using System.Text.RegularExpressions;

var builder = WebApplication.CreateBuilder(args);
builder.Services.AddProblemDetails();
builder.Services.AddScoped<ScanRepository>();
var app = builder.Build();
app.UseExceptionHandler(); // Return generic ProblemDetails, not database exception text.
app.UseDefaultFiles();
app.UseStaticFiles();

// Read-only operational search. All filters are validated before reaching SQL Server.
app.MapGet("/api/scans", async (string? tracking, string? status, int? page,
    ScanRepository repository, CancellationToken ct) =>
{
    tracking = tracking?.Trim().ToUpperInvariant();
    status = status?.Trim();
    var errors = new Dictionary<string, string[]>();
    if (!string.IsNullOrEmpty(tracking) && !Regex.IsMatch(tracking, "^[A-Z0-9-]{1,24}$"))
        errors["tracking"] = ["Use 1–24 letters, numbers or hyphens."];
    if (!string.IsNullOrEmpty(status) && status is not ("Received" or "Routed" or "Exception"))
        errors["status"] = ["Select a valid scan status."];
    if (page is < 1 or > 1000) errors["page"] = ["Page must be between 1 and 1000."];
    if (errors.Count > 0) return Results.ValidationProblem(errors);
    return Results.Ok(await repository.SearchAsync(tracking, status, page ?? 1, ct));
});
app.Run();

public sealed record ScanRow(string TrackingNumber, string Facility, string Status,
    DateTimeOffset ScannedAtUtc, string? ExceptionReason);
public sealed record ScanPage(IReadOnlyList<ScanRow> Items, int Page, bool HasMore);

public sealed class ScanRepository(IConfiguration config)
{
    public async Task<ScanPage> SearchAsync(string? tracking, string? status, int page, CancellationToken ct)
    {
        const int pageSize = 20;
        var connectionString = config.GetConnectionString("Operations")
            ?? throw new InvalidOperationException("Operations connection is not configured.");
        await using var connection = new SqlConnection(connectionString);
        await connection.OpenAsync(ct);
        await using var command = new SqlCommand("dbo.SearchScans", connection)
        { CommandType = CommandType.StoredProcedure, CommandTimeout = 15 };
        // Explicit parameter types avoid implicit conversions and SQL injection.
        command.Parameters.Add("@TrackingNumber", SqlDbType.VarChar, 24).Value =
            string.IsNullOrEmpty(tracking) ? DBNull.Value : tracking;
        command.Parameters.Add("@Status", SqlDbType.VarChar, 12).Value =
            string.IsNullOrEmpty(status) ? DBNull.Value : status;
        command.Parameters.Add("@Page", SqlDbType.Int).Value = page;
        command.Parameters.Add("@PageSize", SqlDbType.Int).Value = pageSize;
        var rows = new List<ScanRow>();
        await using var reader = await command.ExecuteReaderAsync(ct);
        while (await reader.ReadAsync(ct))
            rows.Add(new(reader.GetString(0), reader.GetString(1), reader.GetString(2),
                new DateTimeOffset(DateTime.SpecifyKind(reader.GetDateTime(3), DateTimeKind.Utc)),
                reader.IsDBNull(4) ? null : reader.GetString(4)));
        var hasMore = rows.Count > pageSize;
        if (hasMore) rows.RemoveAt(pageSize);
        return new ScanPage(rows, page, hasMore && page < 1000);
    }
}
