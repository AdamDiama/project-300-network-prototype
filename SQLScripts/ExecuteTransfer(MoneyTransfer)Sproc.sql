USE BankingNetworkDB;
GO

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
