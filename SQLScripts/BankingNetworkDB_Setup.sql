USE master;
GO

CREATE DATABASE BankingNetworkDB;

GO

USE BankingNetworkDB;
GO

/*
   1. SCHEMAS
*/

EXEC('CREATE SCHEMA Banking;');
GO

EXEC('CREATE SCHEMA SecurityAudit;');
GO

EXEC('CREATE SCHEMA Reporting;');
GO

/*
   2. TABLES & CONSTRAINTS
*/

-- CustomerTBL: Stores basic client info and Customer OLB login attributes
CREATE TABLE Banking.CustomerTBL (
    CustomerID     INT IDENTITY(1,1) NOT NULL,
    OLBUsername    NVARCHAR(100)     NULL,
    FirstName      NVARCHAR(100)     NOT NULL,
    LastName       NVARCHAR(100)     NOT NULL,
    Email          NVARCHAR(255)     NOT NULL,
    Phone          NVARCHAR(30)      NULL,
    Address        NVARCHAR(255)     NULL,
    LastLoginAt    DATETIME2(3)      NULL,

    CONSTRAINT PK_CustomerTBL PRIMARY KEY CLUSTERED (CustomerID),
    CONSTRAINT UQ_CustomerTBL_Email UNIQUE (Email),
    CONSTRAINT UQ_CustomerTBL_OLBUsername UNIQUE (OLBUsername),
    CONSTRAINT CK_CustomerTBL_Email_Format CHECK (Email LIKE '%_@_%.__%')
);
GO

-- AccountsTBL: Links customers to bank accounts
CREATE TABLE Banking.AccountsTBL (
    AccountID      INT IDENTITY(1,1) NOT NULL,
    CustomerID     INT               NOT NULL,
    AccountType    NVARCHAR(20)      NOT NULL,
    Balance        DECIMAL(18, 2)    NOT NULL CONSTRAINT DF_AccountsTBL_Balance DEFAULT (0.00),

    CONSTRAINT PK_AccountsTBL PRIMARY KEY CLUSTERED (AccountID),
    CONSTRAINT FK_AccountsTBL_CustomerTBL FOREIGN KEY (CustomerID)
        REFERENCES Banking.CustomerTBL (CustomerID)
        ON UPDATE NO ACTION
        ON DELETE NO ACTION,
    CONSTRAINT CK_AccountsTBL_AccountType CHECK (AccountType IN (N'Debit', N'Savings')),
    CONSTRAINT CK_AccountsTBL_Balance_NonNegative CHECK (Balance >= 0.00)
);
GO

-- EmployeeTBL: Stores bank staff details for internal access control
CREATE TABLE Banking.EmployeeTBL (
    EmployeeID     INT IDENTITY(1,1) NOT NULL,
    FirstName      NVARCHAR(100)     NOT NULL,
    LastName       NVARCHAR(100)     NOT NULL,
    Role           NVARCHAR(100)     NOT NULL,
    ADAccountName  NVARCHAR(128)     NULL,

    CONSTRAINT PK_EmployeeTBL PRIMARY KEY CLUSTERED (EmployeeID),
    CONSTRAINT UQ_EmployeeTBL_ADAccountName UNIQUE (ADAccountName)
);
GO

-- TransactionsTBL: Logs money movements between accounts
CREATE TABLE Banking.TransactionsTBL (
    TransactionID        BIGINT IDENTITY(1,1) NOT NULL,
    SourceAccountID      INT                  NOT NULL,
    DestinationAccountID INT                  NOT NULL,
    Amount               DECIMAL(18, 2)       NOT NULL,
    [Timestamp]          DATETIME2(3)         NOT NULL CONSTRAINT DF_TransactionsTBL_Timestamp DEFAULT SYSUTCDATETIME(),
    Status               NVARCHAR(20)         NOT NULL CONSTRAINT DF_TransactionsTBL_Status DEFAULT (N'Completed'),

    CONSTRAINT PK_TransactionsTBL PRIMARY KEY CLUSTERED (TransactionID),
    CONSTRAINT FK_TransactionsTBL_SourceAccount FOREIGN KEY (SourceAccountID)
        REFERENCES Banking.AccountsTBL (AccountID)
        ON UPDATE NO ACTION
        ON DELETE NO ACTION,
    CONSTRAINT FK_TransactionsTBL_DestinationAccount FOREIGN KEY (DestinationAccountID)
        REFERENCES Banking.AccountsTBL (AccountID)
        ON UPDATE NO ACTION
        ON DELETE NO ACTION,
    CONSTRAINT CK_TransactionsTBL_Amount_Positive CHECK (Amount > 0.00),
    CONSTRAINT CK_TransactionsTBL_DifferentAccounts CHECK (SourceAccountID <> DestinationAccountID),
    CONSTRAINT CK_TransactionsTBL_Status CHECK (Status IN (N'Pending', N'Completed', N'Failed', N'Reversed'))
);
GO

-- MFAuthTBL: Logs and updates whenever an MFA request goes through (Microsoft Authenticator)
CREATE TABLE SecurityAudit.MFAuthTBL (
    MFARequestID   BIGINT IDENTITY(1,1) NOT NULL,
    TargetUser     NVARCHAR(255)        NOT NULL,
    UserType       NVARCHAR(20)         NOT NULL CONSTRAINT DF_MFAuthTBL_UserType DEFAULT (N'Customer'),
    CustomerID     INT                  NULL,
    EmployeeID     INT                  NULL,
    MFAMethod      NVARCHAR(30)         NOT NULL CONSTRAINT DF_MFAuthTBL_MFAMethod DEFAULT (N'TOTP'),
    RequestStatus  NVARCHAR(20)         NOT NULL CONSTRAINT DF_MFAuthTBL_Status DEFAULT (N'Pending'),
    RequestedAt    DATETIME2(3)         NOT NULL CONSTRAINT DF_MFAuthTBL_RequestedAt DEFAULT SYSUTCDATETIME(),
    UpdatedAt      DATETIME2(3)         NOT NULL CONSTRAINT DF_MFAuthTBL_UpdatedAt DEFAULT SYSUTCDATETIME(),
    CompletedAt    DATETIME2(3)         NULL,
    SourceIP       NVARCHAR(45)         NULL,
    Details        NVARCHAR(255)        NULL,

    CONSTRAINT PK_MFAuthTBL PRIMARY KEY CLUSTERED (MFARequestID),
    CONSTRAINT FK_MFAuthTBL_CustomerTBL FOREIGN KEY (CustomerID)
        REFERENCES Banking.CustomerTBL (CustomerID)
        ON UPDATE NO ACTION
        ON DELETE NO ACTION,
    CONSTRAINT FK_MFAuthTBL_EmployeeTBL FOREIGN KEY (EmployeeID)
        REFERENCES Banking.EmployeeTBL (EmployeeID)
        ON UPDATE NO ACTION
        ON DELETE NO ACTION,
    CONSTRAINT CK_MFAuthTBL_UserType CHECK (UserType IN (N'Customer', N'Employee')),
    CONSTRAINT CK_MFAuthTBL_MFAMethod CHECK (MFAMethod IN (N'TOTP', N'AuthenticatorApp', N'SMS', N'EmailOTP', N'HardwareKey', N'Push')),
    CONSTRAINT CK_MFAuthTBL_RequestStatus CHECK (RequestStatus IN (N'Pending', N'Approved', N'Denied', N'Expired', N'Error'))
);
GO

/*
   3. TRIGGER TO AUTO-UPDATE MFAuthTBL WHEN A REQUEST IS INSERTED/UPDATED
*/

CREATE TRIGGER SecurityAudit.TR_MFAuthTBL_UpdateTimestamp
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

/*
   4. STORED PROCEDURE FOR ATOMIC MONEY TRANSFERS
*/

CREATE PROCEDURE Banking.ExecuteTransfer
    @SourceAccountID      INT,
    @DestinationAccountID INT,
    @Amount               DECIMAL(18, 2),
    @TransactionID        BIGINT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @Amount <= 0.00
        THROW 50001, 'Transfer amount must be greater than zero.', 1;

    IF @SourceAccountID = @DestinationAccountID
        THROW 50002, 'Source and destination accounts must be different.', 1;

    DECLARE @FirstID INT = CASE WHEN @SourceAccountID < @DestinationAccountID THEN @SourceAccountID ELSE @DestinationAccountID END;
    DECLARE @SecondID INT = CASE WHEN @SourceAccountID < @DestinationAccountID THEN @DestinationAccountID ELSE @SourceAccountID END;

    BEGIN TRANSACTION;

    SELECT AccountID
    FROM Banking.AccountsTBL WITH (UPDLOCK, HOLDLOCK)
    WHERE AccountID IN (@FirstID, @SecondID);

    DECLARE @SourceBalance DECIMAL(18, 2);
    SELECT @SourceBalance = Balance
    FROM Banking.AccountsTBL
    WHERE AccountID = @SourceAccountID;

    IF @SourceBalance IS NULL
        THROW 50003, 'Source account does not exist.', 1;

    IF NOT EXISTS (SELECT 1 FROM Banking.AccountsTBL WHERE AccountID = @DestinationAccountID)
        THROW 50004, 'Destination account does not exist.', 1;

    IF @SourceBalance < @Amount
        THROW 50005, 'Insufficient funds in source account.', 1;

    UPDATE Banking.AccountsTBL
    SET Balance = Balance - @Amount
    WHERE AccountID = @SourceAccountID;

    UPDATE Banking.AccountsTBL
    SET Balance = Balance + @Amount
    WHERE AccountID = @DestinationAccountID;

    INSERT INTO Banking.TransactionsTBL (
        SourceAccountID,
        DestinationAccountID,
        Amount,
        Status
    )
    VALUES (
        @SourceAccountID,
        @DestinationAccountID,
        @Amount,
        N'Completed'
    );

    SET @TransactionID = SCOPE_IDENTITY();

    COMMIT TRANSACTION;
END;
GO

/*
   5. INDEXES FOR FOREIGN KEYS & COMMON LOOKUPS
*/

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

/*
   6. READ-ONLY VIEWS & ROLE PERMISSIONS
*/

CREATE VIEW Reporting.vw_TransactionsReadOnly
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

CREATE VIEW Reporting.vw_MFAuthReadOnly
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

IF DATABASE_PRINCIPAL_ID(N'EmployeeReadOnlyRole') IS NULL
    CREATE ROLE EmployeeReadOnlyRole;
GO

GRANT SELECT ON SCHEMA::Reporting TO EmployeeReadOnlyRole;
DENY INSERT, UPDATE, DELETE, ALTER, CONTROL ON Banking.TransactionsTBL TO EmployeeReadOnlyRole;
DENY INSERT, UPDATE, DELETE, ALTER, CONTROL ON SecurityAudit.MFAuthTBL TO EmployeeReadOnlyRole;
DENY ALTER ON SCHEMA::Banking TO EmployeeReadOnlyRole;
DENY ALTER ON SCHEMA::SecurityAudit TO EmployeeReadOnlyRole;
GO

IF DATABASE_PRINCIPAL_ID(N'OLBAppServiceRole') IS NULL
    CREATE ROLE OLBAppServiceRole;
GO

GRANT SELECT ON Banking.CustomerTBL TO OLBAppServiceRole;
GRANT UPDATE (LastLoginAt) ON Banking.CustomerTBL TO OLBAppServiceRole;
GRANT SELECT, UPDATE ON Banking.AccountsTBL TO OLBAppServiceRole;
GRANT SELECT, INSERT ON Banking.TransactionsTBL TO OLBAppServiceRole;
GRANT EXECUTE ON Banking.ExecuteTransfer TO OLBAppServiceRole;
GRANT SELECT, INSERT, UPDATE ON SecurityAudit.MFAuthTBL TO OLBAppServiceRole;
GO
