INSERT dbo.Package VALUES ('DEMO-1001'),('DEMO-1002'),('DEMO-1003');
INSERT dbo.ScanEvent(SourceEventId,TrackingNumber,Facility,Status,ScannedAtUtc,ExceptionReason) VALUES
('EV-1','DEMO-1001','HUB-A','Received','2026-01-15T09:00:00',NULL),
('EV-2','DEMO-1001','HUB-A','Routed','2026-01-15T09:04:00',NULL),
('EV-3','DEMO-1002','HUB-B','Exception','2026-01-15T09:06:00','Unreadable barcode'),
('EV-4','DEMO-1003','HUB-B','Exception','2026-01-15T09:10:00','Routing mismatch');
