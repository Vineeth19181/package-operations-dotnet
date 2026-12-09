-- Raw columns preserve invalid source values for investigation.
CREATE TABLE dbo.LegacyScanStage (
    StageId bigint IDENTITY PRIMARY KEY,
    BatchId uniqueidentifier NOT NULL,
    SourceEventId varchar(50) NULL, TrackingNumber varchar(24) NULL,
    Facility varchar(20) NULL, Status varchar(12) NULL,
    ScanTimeText varchar(40) NULL, ExceptionReason nvarchar(200) NULL,
    ProcessedAtUtc datetime2(0) NULL, Disposition varchar(20) NULL
);
CREATE INDEX IX_LegacyScanStage_Batch ON dbo.LegacyScanStage(BatchId, ProcessedAtUtc);
GO
CREATE PROCEDURE dbo.ImportLegacyScans @BatchId uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRAN;
        -- Serialize import writers to make duplicate detection deterministic.
        DECLARE @LockResult int;
        EXEC @LockResult = sys.sp_getapplock @Resource='LegacyScanImport', @LockMode='Exclusive', @LockOwner='Transaction', @LockTimeout=10000;
        IF @LockResult < 0 THROW 50003, 'Could not acquire import lock.', 1;
        SELECT s.StageId, s.SourceEventId, s.TrackingNumber, s.Facility, s.Status,
            TRY_CONVERT(datetime2(0), s.ScanTimeText, 126) AS ScannedAtUtc, s.ExceptionReason,
            CAST(CASE WHEN NULLIF(TRIM(s.SourceEventId),'') IS NULL
                OR NULLIF(TRIM(s.TrackingNumber),'') IS NULL OR p.TrackingNumber IS NULL
                OR NULLIF(TRIM(s.Facility),'') IS NULL OR s.Status IS NULL
                OR s.Status NOT IN ('Received','Routed','Exception')
                OR TRY_CONVERT(datetime2(0),s.ScanTimeText,126) IS NULL
                OR (s.Status='Exception' AND NULLIF(TRIM(s.ExceptionReason),'') IS NULL)
                THEN 0 ELSE 1 END AS bit) AS IsValid
        INTO #Candidates FROM dbo.LegacyScanStage s
        LEFT JOIN dbo.Package p ON p.TrackingNumber=s.TrackingNumber
        WHERE s.BatchId=@BatchId AND s.ProcessedAtUtc IS NULL;
        SELECT *, ROW_NUMBER() OVER(PARTITION BY SourceEventId ORDER BY StageId) AS rn
        INTO #Valid FROM #Candidates WHERE IsValid=1;
        -- Only one row per source event is imported; reruns do not insert duplicates.
        INSERT dbo.ScanEvent(SourceEventId, TrackingNumber, Facility, Status, ScannedAtUtc, ExceptionReason)
        SELECT v.SourceEventId,v.TrackingNumber,v.Facility,v.Status,v.ScannedAtUtc,v.ExceptionReason
        FROM #Valid v WHERE v.rn=1 AND NOT EXISTS
            (SELECT 1 FROM dbo.ScanEvent e WITH (UPDLOCK,HOLDLOCK) WHERE e.SourceEventId=v.SourceEventId);
        -- Record accepted versus invalid or already-existing events; source IDs are immutable.
        UPDATE s SET ProcessedAtUtc=SYSUTCDATETIME(), Disposition=
            CASE WHEN c.IsValid=0 THEN 'Rejected' ELSE 'AcceptedOrDuplicate' END
        FROM dbo.LegacyScanStage s JOIN #Candidates c ON c.StageId=s.StageId;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO
