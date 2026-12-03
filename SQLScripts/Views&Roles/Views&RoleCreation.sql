USE BankingNetworkDB;
GO

CREATE VIEW Reporting.view_TransactionsReadOnly
AS
SELECT
    TransactionID,
    SourceAccountID,
    DestinationAccountID,
    Amount,
    [Timestamp],
    Status
FROM Banking.TransactionsTBL;
GO

CREATE VIEW Reporting.view_MFAuthReadOnly
AS
SELECT
    MFARequestID,
    TargetUser,
    UserType,
    CustomerID,
    EmployeeID,
    MFAMethod,
    RequestStatus,
    RequestedAt,
    UpdatedAt,
    CompletedAt,
    SourceIP,
    Details
FROM SecurityAudit.MFAuthTBL;
GO

CREATE ROLE EmployeeReadOnlyRole;
