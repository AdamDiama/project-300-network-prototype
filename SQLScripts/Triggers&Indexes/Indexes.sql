/*
Indexes for foreign keys & lookups
*/

USE BankingNetworkDB;
GO

CREATE NONCLUSTERED INDEX IX_AccountsTBL_CustomerID
    ON Banking.AccountsTBL (CustomerID)
    INCLUDE (AccountType, Balance);
GO

CREATE NONCLUSTERED INDEX IX_TransactionsTBL_SourceAccountID_Timestamp
    ON Banking.TransactionsTBL (SourceAccountID, [Timestamp] DESC)
    INCLUDE (DestinationAccountID, Amount, Status);
GO

CREATE NONCLUSTERED INDEX IX_TransactionsTBL_DestinationAccountID_Timestamp
    ON Banking.TransactionsTBL (DestinationAccountID, [Timestamp] DESC)
    INCLUDE (SourceAccountID, Amount, Status);
GO

CREATE NONCLUSTERED INDEX IX_MFAuthTBL_TargetUser_RequestedAt
    ON SecurityAudit.MFAuthTBL (TargetUser, RequestedAt DESC)
    INCLUDE (CustomerID, MFAMethod, RequestStatus, UpdatedAt, CompletedAt);
GO

CREATE NONCLUSTERED INDEX IX_MFAuthTBL_Status_UpdatedAt
    ON SecurityAudit.MFAuthTBL (RequestStatus, UpdatedAt DESC);
GO
