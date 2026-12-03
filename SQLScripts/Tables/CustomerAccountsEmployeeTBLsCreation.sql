USE BankingNetworkDB;
GO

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

-- AccountsTBL: Links customers to bank accounts (Debit / Savings)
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
