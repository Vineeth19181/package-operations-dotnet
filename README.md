# Package Operations — independent code sample

An original, synthetic logistics scenario inspired by common warehouse scanning and legacy modernization workflows. This is not UPS source code, a reproduction of its architecture, or evidence that the author used SQL Server, SSRS or SSIS at UPS. No proprietary data, credentials, internal endpoints or business rules are included.

## Scope
ASP.NET Core 8 / C#, parameterized SQL Server stored procedures, indexed scan search, exception summary report (RDL), legacy CSV ETL with an SSIS implementation specification, accessible HTML5/Sass/JavaScript UI, Playwright/axe test suite and Azure DevOps build/test/publish pipeline. The sample deliberately focuses on SQL and accessibility rather than a large frontend framework.

```
Browser (semantic HTML / JS)
  -> GET /api/scans -> ASP.NET Core -> dbo.SearchScans -> SQL Server
Legacy CSV -> SSIS design -> staging -> dbo.ImportLegacyScans -> SQL Server
SSRS report -> dbo.ExceptionSummary -> SQL Server
```

## Run locally
1. Install the .NET 8 SDK, SQL Server 2017 or later (2019/2022 recommended), and SSMS. Create a new empty database named `PackageOperations`. Run `sql/01-schema.sql`, `02-etl.sql`, then `03-seed.sql` in that database. Run `04-checks.sql` to check ETL deduplication and inspect plans and I/O. Scripts 01–03 are one-time setup, not repeatable migrations.
2. In PowerShell, from the repository root, configure the connection string with your own local SQL Server instance. The example uses Windows integrated security and is intended for a local test server only. For a trusted production certificate, keep TrustServerCertificate disabled.
   ```powershell
   $env:ConnectionStrings__Operations = 'Server=localhost;Database=PackageOperations;Integrated Security=True;Encrypt=True;TrustServerCertificate=True'
   dotnet run --project src/PackageOperations --no-launch-profile --urls http://127.0.0.1:5080
   ```
3. Open http://127.0.0.1:5080 and search `DEMO-1001` or select Exception. Test the API directly: `/api/scans?tracking=DEMO-1001&page=1`. Invalid filters return HTTP 400. Scan search returns at most 20 records with a hasMore flag.
4. Open the SSRS report and follow `reports/README.md`. Follow `ssis/README.md` to create and execute the actual package in Visual Studio/SSDT; the package binary/XML is not included.
5. With Node.js and .NET installed, run `cd tests`, `npm install`, `npx playwright install chromium`, `npm test`. Tests start the local API; the browser tests intercept scan-data responses so SQL Server is not required for those tests. They do not prove database integration. The build pipeline uses the same tests. Generate and commit a dependency lockfile before adopting this pipeline for a real project.
6. Follow `docs/accessibility-review.md` for JAWS and manual checks. Document actual results before claiming accessibility compliance.

## Engineering decisions
- Explicit SQL parameter types and bounded filters; no dynamic string concatenation of SQL.
- Covering indexes, deterministic tie-breaker for equal timestamps, half-open report dates, and plan/I/O review script. No measured performance gains are claimed. OFFSET is simple but can become expensive or shift under concurrent inserts; use keyset pagination for high-volume stable navigation.
- Import uses a source-event unique key, transaction, validation and batch dispositions. It assumes immutable source IDs and existing package master records. Repeated IDs with changed data are not reconciled; an enterprise workflow would quarantine conflicts and add a batch ledger and automated recovery.
- Accessible semantic controls, focus management, live messages, text-based status, responsive layout and a manual test matrix. `styles.css` is checked in; the Sass source is provided for maintainers.
- Generic error responses, no credentials in the repository, no actual customer data. Demo has no authentication or authorization and must not be exposed publicly. Production requires SSO/RBAC, TLS, least-privilege database roles, audit controls, logging and approved deployment processes. Pipeline publishes a build artifact, not a live deployment.

## Validation status
Source files were authored for this sample. JavaScript syntax, JSON/XML well-formedness and archive integrity are checked locally. The .NET SDK, SQL Server, SSRS, SSIS and JAWS are not available in the authoring environment. Compilation, database execution, browser/axe tests, SSRS report rendering, SSIS package creation/execution and manual accessibility verification remain to be performed. Do not represent these as completed tests or a production implementation.
