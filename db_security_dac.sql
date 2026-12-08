
/* ==========================================
   PART 1: DAC IMPLEMENTATION
   Database: DatabaseteamDB
   ========================================== */


/* STEP 1: Create Database */

USE master;
GO

IF DB_ID('DatabaseteamDB') IS NULL
BEGIN
    CREATE DATABASE DatabaseteamDB;
END;
GO


/* STEP 2: Create Server Logins */

IF NOT EXISTS (
    SELECT 1
    FROM sys.server_principals
    WHERE name = 'user_public'
)
BEGIN
    CREATE LOGIN user_public
    WITH PASSWORD = 'REPLACE_WITH_YOUR_OWN';
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.server_principals
    WHERE name = 'user_admin'
)
BEGIN
    CREATE LOGIN user_admin
    WITH PASSWORD = 'REPLACE_WITH_YOUR_OWN';
END;
GO


/* STEP 3: Create Table and Insert Data */

USE DatabaseteamDB;
GO

IF OBJECT_ID('dbo.Employees', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Employees
    (
        EmpID INT PRIMARY KEY,
        FullName VARCHAR(50),
        Salary DECIMAL(10,2)
    );

    INSERT INTO dbo.Employees (EmpID, FullName, Salary)
    VALUES
        (1, 'Ali',   120000),
        (2, 'Asser', 110000),
        (3, 'Mona',  100000),
        (4, 'Fatma',  90000),
        (5, 'Gehad',  80000),
        (6, 'Ahmed',  70000);
END;
GO


/* STEP 4: Map Logins to Database Users */

IF DATABASE_PRINCIPAL_ID('general') IS NULL
BEGIN
    CREATE USER general FOR LOGIN user_public;
END;
GO

IF DATABASE_PRINCIPAL_ID('admin1') IS NULL
BEGIN
    CREATE USER admin1 FOR LOGIN user_admin;
END;
GO


/* STEP 5: Create Roles */

IF DATABASE_PRINCIPAL_ID('public_role') IS NULL
    CREATE ROLE public_role;
GO

IF DATABASE_PRINCIPAL_ID('admin_role') IS NULL
    CREATE ROLE admin_role;
GO


/* STEP 6: Assign Users to Roles */

IF NOT EXISTS (
    SELECT 1
    FROM sys.database_role_members rm
    JOIN sys.database_principals r
        ON rm.role_principal_id = r.principal_id
    JOIN sys.database_principals u
        ON rm.member_principal_id = u.principal_id
    WHERE r.name = 'public_role'
      AND u.name = 'general'
)
BEGIN
    ALTER ROLE public_role ADD MEMBER general;
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.database_role_members rm
    JOIN sys.database_principals r
        ON rm.role_principal_id = r.principal_id
    JOIN sys.database_principals u
        ON rm.member_principal_id = u.principal_id
    WHERE r.name = 'admin_role'
      AND u.name = 'admin1'
)
BEGIN
    ALTER ROLE admin_role ADD MEMBER admin1;
END;
GO


/* STEP 7: Apply Least Privilege */

DENY SELECT ON OBJECT::dbo.Employees TO public_role;

GRANT SELECT, INSERT, UPDATE, DELETE
ON OBJECT::dbo.Employees TO admin_role;
GO


/* STEP 8: Create Public View */

CREATE OR ALTER VIEW dbo.vw_Employees_Public
AS
SELECT
    EmpID,
    FullName,
    CAST('REDACTED' AS VARCHAR(20)) AS Salary
FROM dbo.Employees;
GO


/* STEP 9: Grant Access to the View */

GRANT SELECT
ON OBJECT::dbo.vw_Employees_Public
TO public_role;
GO


/* STEP 10: Test Public User Permissions */

EXECUTE AS USER = 'general';

-- Expected: Permission denied on the original table.
SELECT * FROM dbo.Employees;

-- Expected: The view returns employee IDs and names,
-- with Salary displayed as REDACTED.
SELECT * FROM dbo.vw_Employees_Public;

REVERT;
GO


/* STEP 11: Test Admin Permissions */

EXECUTE AS USER = 'admin1';

-- Expected: The original employee table is accessible.
SELECT * FROM dbo.Employees;

REVERT;
GO


/* STEP 12: Demonstrate an Indirect Access Attack */

-- Create a deliberately unsafe view that exposes real salaries.
-- This simulates a security misconfiguration.

CREATE OR ALTER VIEW dbo.vw_Employees_Unsafe
AS
SELECT EmpID, FullName, Salary
FROM dbo.Employees;
GO

-- WARNING:
-- This grant is intentionally unsafe and is included only
-- to demonstrate the attack in the assignment.

GRANT SELECT
ON OBJECT::dbo.vw_Employees_Unsafe
TO public_role;
GO

-- Test the unsafe view as the public user.
-- Depending on ownership chaining and the database permissions,
-- the user may be able to read real salaries through this view.

EXECUTE AS USER = 'general';

SELECT * FROM dbo.vw_Employees_Unsafe;

REVERT;
GO


/* STEP 13: Fix the Indirect Access Vulnerability */

-- Remove access to the unsafe view.
REVOKE SELECT
ON OBJECT::dbo.vw_Employees_Unsafe
FROM public_role;
GO

-- The public user should use only the redacted view.
GRANT SELECT
ON OBJECT::dbo.vw_Employees_Public
TO public_role;
GO

-- Final security test.

EXECUTE AS USER = 'general';

-- Expected: Permission denied.
SELECT * FROM dbo.Employees;

-- Expected: Only redacted salaries are visible.
SELECT * FROM dbo.vw_Employees_Public;

-- Expected: Permission denied after the unsafe view is revoked.
SELECT * FROM dbo.vw_Employees_Unsafe;

REVERT;
GO


