USE BankingNetworkDB;
GO

/*
Defining database role permissions to enfoce leact privilege and seperation of duties
*/

GRANT SELECT ON SCHEMA::Reporting TO EmployeeReadOnlyRole;
DENY INSERT, UPDATE, DELETE, ALTER, CONTROL ON Banking.TransactionsTBL TO EmployeeReadOnlyRole;
DENY INSERT, UPDATE, DELETE, ALTER, CONTROL ON SecurityAudit.MFAuthTBL TO EmployeeReadOnlyRole;
DENY ALTER ON SCHEMA::Banking TO EmployeeReadOnlyRole;
DENY ALTER ON SCHEMA::SecurityAudit TO EmployeeReadOnlyRole;
GO

CREATE ROLE OLBAppServiceRole;

GRANT SELECT ON Banking.CustomerTBL TO OLBAppServiceRole;
GRANT UPDATE (LastLoginAt) ON Banking.CustomerTBL TO OLBAppServiceRole;
GRANT SELECT, UPDATE ON Banking.AccountsTBL TO OLBAppServiceRole;
GRANT SELECT, INSERT ON Banking.TransactionsTBL TO OLBAppServiceRole;
GRANT EXECUTE ON Banking.ExecuteTransfer TO OLBAppServiceRole;
GRANT SELECT, INSERT, UPDATE ON SecurityAudit.MFAuthTBL TO OLBAppServiceRole;
GO
