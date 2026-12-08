
USE DatabaseteamDB;
GO

/* STEP 1: Create roles only if they do not exist */

IF DATABASE_PRINCIPAL_ID('read_onlyX') IS NULL
EXEC('CREATE ROLE read_onlyX');
GO

IF DATABASE_PRINCIPAL_ID('insert_onlyX') IS NULL
EXEC('CREATE ROLE insert_onlyX');
GO

IF DATABASE_PRINCIPAL_ID('power_user') IS NULL
EXEC('CREATE ROLE power_user');
GO

/* STEP 2: Create users only if they do not exist */

USE DatabaseteamDB;
GO

PRINT 'STEP 2: Existing users will be reused.';
GO

/* STEP 3: Assign permissions */

GRANT SELECT ON OBJECT::dbo.Employees TO read_onlyX;
GRANT INSERT ON OBJECT::dbo.Employees TO insert_onlyX;
GO

/* STEP 4: Assign users to their roles */

IF NOT EXISTS (
SELECT 1
FROM sys.database_role_members
WHERE role_principal_id = DATABASE_PRINCIPAL_ID('read_onlyX')
AND member_principal_id = DATABASE_PRINCIPAL_ID('rbac_reader')
)
ALTER ROLE read_onlyX ADD MEMBER rbac_reader;
GO

IF NOT EXISTS (
SELECT 1
FROM sys.database_role_members
WHERE role_principal_id = DATABASE_PRINCIPAL_ID('insert_onlyX')
AND member_principal_id = DATABASE_PRINCIPAL_ID('rbac_inserter')
)
ALTER ROLE insert_onlyX ADD MEMBER rbac_inserter;
GO

/* STEP 5: Remove old test records */

DELETE FROM dbo.Employees
WHERE EmpID IN (9001, 9002, 9003, 9004);
GO

/* STEP 6: Test reader */

EXECUTE AS USER = 'rbac_reader';
SELECT * FROM dbo.Employees;
REVERT;
GO

EXECUTE AS USER = 'rbac_reader';

BEGIN TRY
INSERT INTO dbo.Employees (EmpID, FullName, Salary)
VALUES (9001, 'TestReader', 50000);

PRINT 'ERROR: Reader unexpectedly inserted a row.';

END TRY
BEGIN CATCH
PRINT 'PASS: Reader cannot INSERT.';
END CATCH;

REVERT;
GO

/* STEP 7: Test inserter */

EXECUTE AS USER = 'rbac_inserter';

BEGIN TRY
INSERT INTO dbo.Employees (EmpID, FullName, Salary)
VALUES (9002, 'TestInserter', 60000);

PRINT 'PASS: Inserter can INSERT.';

END TRY
BEGIN CATCH
PRINT 'INSERT FAILED: Check the error message.';
END CATCH;

REVERT;
GO

EXECUTE AS USER = 'rbac_inserter';

BEGIN TRY
SELECT * FROM dbo.Employees;
PRINT 'WARNING: Inserter can SELECT; check other permissions.';
END TRY
BEGIN CATCH
PRINT 'PASS: Inserter cannot SELECT.';
END CATCH;

REVERT;
GO

/* STEP 8: Make power_user inherit both roles */

IF NOT EXISTS (
SELECT 1
FROM sys.database_role_members
WHERE role_principal_id = DATABASE_PRINCIPAL_ID('read_onlyX')
AND member_principal_id = DATABASE_PRINCIPAL_ID('power_user')
)
ALTER ROLE read_onlyX ADD MEMBER power_user;
GO

IF NOT EXISTS (
SELECT 1
FROM sys.database_role_members
WHERE role_principal_id = DATABASE_PRINCIPAL_ID('insert_onlyX')
AND member_principal_id = DATABASE_PRINCIPAL_ID('power_user')
)
ALTER ROLE insert_onlyX ADD MEMBER power_user;
GO

IF NOT EXISTS (
SELECT 1
FROM sys.database_role_members
WHERE role_principal_id = DATABASE_PRINCIPAL_ID('power_user')
AND member_principal_id = DATABASE_PRINCIPAL_ID('rbac_power')
)
ALTER ROLE power_user ADD MEMBER rbac_power;
GO

/* STEP 9: Test power_user before removing insert_onlyX */

EXECUTE AS USER = 'rbac_power';
SELECT * FROM dbo.Employees;
REVERT;
GO

EXECUTE AS USER = 'rbac_power';

BEGIN TRY
INSERT INTO dbo.Employees (EmpID, FullName, Salary)
VALUES (9003, 'TestPower', 70000);

PRINT 'PASS: Power user can INSERT before role removal.';

END TRY
BEGIN CATCH
PRINT 'INSERT FAILED: Check the error message.';
END CATCH;

REVERT;
GO

/* STEP 10: Remove insert_onlyX membership from power_user */

ALTER ROLE insert_onlyX DROP MEMBER power_user;
GO

/* STEP 11: Test power_user after role removal */

EXECUTE AS USER = 'rbac_power';
SELECT * FROM dbo.Employees;
REVERT;
GO

EXECUTE AS USER = 'rbac_power';

BEGIN TRY
INSERT INTO dbo.Employees (EmpID, FullName, Salary)
VALUES (9004, 'TestAfterRemoval', 80000);

PRINT 'WARNING: INSERT still works; check other permissions.';

END TRY
BEGIN CATCH
PRINT 'PASS: Power user cannot INSERT after role removal.';
END CATCH;

REVERT;
GO

/* STEP 12: Clean up and verify */

DELETE FROM dbo.Employees
WHERE EmpID IN (9001, 9002, 9003, 9004);
GO

SELECT COUNT(*) AS TotalEmployees
FROM dbo.Employees;
GO

PRINT 'PART 2 RBAC TESTS COMPLETED';
GO


