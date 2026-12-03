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

-- MFAuthTBL: Logs and updates whenever an MFA request goes through Microsoft Authenticator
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
