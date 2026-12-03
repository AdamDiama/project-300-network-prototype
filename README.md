[readme.md](https://github.com/user-attachments/files/35773499/readme.md)
# BankingNetworkDB — Project 300 Simple Banking Network

A relational database and security architecture for the **Project 300** simple banking network (`BankingNetworkDB`), built with Microsoft SQL Server / SQL Server Management Studio (SSMS), integrated with Active Directory and AWS EC2, and supporting customer Online Banking (OLB) Multi-Factor Authentication (MFA) via Microsoft Authenticator (TOTP).

## Repository Structure

```text
.
├── Database.docx
└── SQLScripts/
    ├── Tables/
    ├── Triggers&Indexes/
    ├── Views&Roles/
    ├── BankingNetworkDB_Setup.sql
    ├── DatabaseCreation.sql
    ├── ExecuteTransfer(MoneyTransfer)Sproc.sql
    └── SchemasCreation.sql
```

### Key Files & Folders

* **`Database.docx`** — Architecture and database design documentation covering system overview, Active Directory + AWS EC2 + SSMS integration, customer OLB MFA flow, and ERD relationships.
* **`SQLScripts/DatabaseCreation.sql`** — Creates the `BankingNetworkDB` database.
* **`SQLScripts/SchemasCreation.sql`** — Creates the logical schemas (`Banking`, `SecurityAudit`, and `Reporting`) to separate operational data, MFA audit logging, and read-only reporting views.
* **`SQLScripts/Tables/`** — Table and constraint definitions for customer records, accounts, employees, transactions, and `MFAuthTBL`.
* **`SQLScripts/Triggers&Indexes/`** — Indexes for lookups and triggers such as automatic timestamp updates on `MFAuthTBL` when MFA requests are created or updated.
* **`SQLScripts/Views&Roles/`** — Read-only reporting views and database role permission scripts (`RolePermissions.sql`), separating read-only staff access from direct table modifications.
* **`SQLScripts/ExecuteTransfer(MoneyTransfer)Sproc.sql`** — Stored procedure handling money transfers between accounts.
* **`SQLScripts/BankingNetworkDB_Setup.sql`** — Combined initialization script for setting up the database schema and tables.

## Architecture & Security Highlights

* **Schemas (`Banking`, `SecurityAudit`, `Reporting`)** — Separates core banking tables, authentication audit logs, and read-only views for cleaner role-based access control.
* **MFA Auditing (`MFAuthTBL`)** — Tracks customer/staff MFA requests (such as TOTP challenges via Microsoft Authenticator) along with status transitions and timestamps.
* **Active Directory, AWS EC2 & SSMS** — Supports hosting and administering SQL Server in an AWS EC2 environment alongside Active Directory domain authentication and SSMS management.
* **Controlled Access** — Restricts direct modifications to transaction and MFA audit tables while exposing read-only views through database roles.

## Execution Order (SQL Scripts)

If running scripts individually in SSMS rather than using the combined setup script, execute them in order:

1. `SQLScripts/DatabaseCreation.sql`
2. `SQLScripts/SchemasCreation.sql`
3. Scripts inside `SQLScripts/Tables/`
4. Scripts inside `SQLScripts/Triggers&Indexes/`
5. `SQLScripts/ExecuteTransfer(MoneyTransfer)Sproc.sql`
6. Scripts inside `SQLScripts/Views&Roles/`
