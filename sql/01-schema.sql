-- Run once in a new, empty SQL Server database named PackageOperations.
CREATE TABLE dbo.Package (
    TrackingNumber varchar(24) NOT NULL CONSTRAINT PK_Package PRIMARY KEY
);
CREATE TABLE dbo.ScanEvent (
    ScanId bigint IDENTITY NOT NULL CONSTRAINT PK_ScanEvent PRIMARY KEY,
    SourceEventId varchar(50) NOT NULL CONSTRAINT UQ_ScanEvent_Source UNIQUE,
    TrackingNumber varchar(24) NOT NULL REFERENCES dbo.Package(TrackingNumber),
    Facility varchar(20) NOT NULL,
    Status varchar(12) NOT NULL CHECK (Status IN ('Received','Routed','Exception')),
    ScannedAtUtc datetime2(0) NOT NULL,
    ExceptionReason nvarchar(200) NULL,
    CONSTRAINT CK_ScanEvent_Reason CHECK (Status <> 'Exception' OR ExceptionReason IS NOT NULL)
);
-- Indexes match exact tracking/status filters and deterministic descending order.
CREATE INDEX IX_ScanEvent_Tracking_Date ON dbo.ScanEvent(TrackingNumber, ScannedAtUtc DESC, ScanId DESC)
    INCLUDE (Facility, Status, ExceptionReason);
CREATE INDEX IX_ScanEvent_Status_Date ON dbo.ScanEvent(Status, ScannedAtUtc DESC, ScanId DESC)
    INCLUDE (TrackingNumber, Facility, ExceptionReason);
CREATE INDEX IX_ScanEvent_Date ON dbo.ScanEvent(ScannedAtUtc DESC, ScanId DESC)
    INCLUDE (TrackingNumber, Facility, Status, ExceptionReason);
GO
CREATE VIEW dbo.LatestPackageScan AS
WITH ranked AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY TrackingNumber ORDER BY ScannedAtUtc DESC, ScanId DESC) AS rn
    FROM dbo.ScanEvent
)
SELECT TrackingNumber, Facility, Status, ScannedAtUtc, ExceptionReason FROM ranked WHERE rn = 1;
GO
CREATE PROCEDURE dbo.SearchScans
    @TrackingNumber varchar(24) = NULL, @Status varchar(12) = NULL,
    @Page int = 1, @PageSize int = 20
AS
BEGIN
    SET NOCOUNT ON;
    IF @Page NOT BETWEEN 1 AND 1000 OR @PageSize NOT BETWEEN 1 AND 100
        THROW 50001, 'Invalid pagination.', 1;
    DECLARE @Offset int = (@Page - 1) * @PageSize;
    DECLARE @Fetch int = @PageSize + 1;
    SELECT TrackingNumber, Facility, Status, ScannedAtUtc, ExceptionReason
    FROM dbo.ScanEvent
    WHERE (@TrackingNumber IS NULL OR TrackingNumber = @TrackingNumber)
      AND (@Status IS NULL OR Status = @Status)
    ORDER BY ScannedAtUtc DESC, ScanId DESC
    OFFSET @Offset ROWS FETCH NEXT @Fetch ROWS ONLY
    OPTION (RECOMPILE); -- Allow optimizer to simplify optional filter predicates; measure compile cost.
END;
GO
CREATE PROCEDURE dbo.ExceptionSummary @FromUtc datetime2(0), @ToUtc datetime2(0)
AS
BEGIN
    SET NOCOUNT ON;
    IF @FromUtc >= @ToUtc THROW 50002, 'Invalid date range.', 1;
    -- Half-open UTC range prevents overlap between consecutive report periods.
    SELECT Facility, COUNT_BIG(*) AS TotalScans,
        SUM(CONVERT(bigint, CASE WHEN Status = 'Exception' THEN 1 ELSE 0 END)) AS ExceptionCount
    FROM dbo.ScanEvent
    WHERE ScannedAtUtc >= @FromUtc AND ScannedAtUtc < @ToUtc
    GROUP BY Facility ORDER BY Facility;
END;
GO
