-- Run after seed in a disposable database. ETL checks roll back their data.
SET STATISTICS IO ON; SET STATISTICS TIME ON;
EXEC dbo.SearchScans @TrackingNumber='DEMO-1001';
EXEC dbo.SearchScans @Status='Exception';
EXEC dbo.ExceptionSummary '2026-01-15','2026-01-16';
SET STATISTICS IO OFF; SET STATISTICS TIME OFF;
-- Enable Actual Execution Plan in SSMS; compare seeks/scans, reads and sorts at realistic volumes.
DECLARE @Batch uniqueidentifier=NEWID();
BEGIN TRAN;
INSERT dbo.LegacyScanStage(BatchId,SourceEventId,TrackingNumber,Facility,Status,ScanTimeText)
VALUES (@Batch,'TEST-ETL','DEMO-1001','HUB-A','Routed','2026-01-15T11:00:00'),
       (@Batch,'TEST-ETL','DEMO-1001','HUB-A','Routed','2026-01-15T11:00:00'),
       (@Batch,'BAD-ETL','DEMO-1001','HUB-A','Routed','invalid');
EXEC dbo.ImportLegacyScans @Batch;
EXEC dbo.ImportLegacyScans @Batch;
IF (SELECT COUNT(*) FROM dbo.ScanEvent WHERE SourceEventId='TEST-ETL') <> 1
    BEGIN ROLLBACK; THROW 50010,'ETL duplicate check failed.',1; END;
IF (SELECT COUNT(*) FROM dbo.LegacyScanStage WHERE BatchId=@Batch AND Disposition='Rejected') <> 1
    BEGIN ROLLBACK; THROW 50011,'ETL rejection check failed.',1; END;
ROLLBACK;
