# SSIS package implementation specification (not a compiled .dtsx)

In Visual Studio with the Integration Services Projects extension, create `ImportLegacyScans.dtsx`. This specification and the executable SQL procedure define a reproducible sample, not a pre-built or tested SSIS package.

1. Set ProtectionLevel to DontSaveSensitive. Create a project-level OLE DB connection manager for the demo SQL database using integrated authentication. Parameterize the CSV path.
2. Use an Execute SQL Task to run `SELECT CONVERT(varchar(36), NEWID()) AS BatchId`. Map the single-row result to a String variable `User::BatchId` (OLE DB result ordinal 0).
3. Add a Data Flow Task. Configure a Flat File Source for `legacy-scans.csv`, comma delimiters, UTF-8, header row. Preserve source values as strings, configure lengths matching the staging schema, and redirect malformed/oversized rows to a separate error output for review. Treat blank optional fields as null.
4. Add Derived Column for `BatchId` (cast `(DT_GUID)@[User::BatchId]`). Map it and the six CSV fields to `dbo.LegacyScanStage` in an OLE DB Destination (fast load). Do not map identity or processing metadata. Set a failure path for file or destination errors.
5. On successful staging, run an Execute SQL Task: `DECLARE @b uniqueidentifier = CONVERT(uniqueidentifier, ?); EXEC dbo.ImportLegacyScans @BatchId=@b;` with OLE DB input parameter ordinal 0 mapped to `User::BatchId` (VARCHAR, length 36). This performs validation, transactional load and deduplication.
6. Verify disposition counts using `SELECT Disposition, COUNT(*) FROM dbo.LegacyScanStage WHERE BatchId = @BatchId GROUP BY Disposition`. Review rejected rows and log batch counts without recording real tracking identifiers. The synthetic CSV should produce two inserted events, one duplicate, and one rejected row on first load; the procedure groups accepted/duplicate rows under a single disposition. Rerunning with a new batch must not insert the same events again.
7. Deploy to SSISDB with environment-specific connection parameters and execution logging. On partial staging failure, investigate the batch before retrying; the sample does not include an automated recovery service.

See Microsoft Learn: [OLE DB destination](https://learn.microsoft.com/en-us/sql/integration-services/lesson-1-7-adding-and-configuring-the-ole-db-destination) and [Execute SQL Task](https://learn.microsoft.com/en-us/sql/integration-services/control-flow/execute-sql-task).
