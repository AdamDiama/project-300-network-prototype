/*
Trigger to auto-update MFAuthTBL when a request is INSERTED/UPDATED
*/

USE BankingNetworkDB;
GO

CREATE OR ALTER TRIGGER SecurityAudit.TR_MFAuthTBL_UpdateTimestamp
ON SecurityAudit.MFAuthTBL
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE m
    SET
        UpdatedAt = SYSUTCDATETIME(),
        CompletedAt = CASE
            WHEN i.RequestStatus IN (N'Approved', N'Denied', N'Expired', N'Error')
                 AND i.CompletedAt IS NULL
            THEN SYSUTCDATETIME()
            WHEN i.RequestStatus = N'Pending'
            THEN NULL
            ELSE i.CompletedAt
        END
    FROM SecurityAudit.MFAuthTBL AS m
    INNER JOIN inserted AS i
        ON m.MFARequestID = i.MFARequestID;
END;
GO
