

USE DatabaseteamDB;
GO

-- Defense: Apply a minimum group size of 6 employees

-- Step 1: Allow the average only if at least 6 employees are included

SELECT
    COUNT(*) AS TotalEmployees,
    AVG(Salary) AS AverageSalary
FROM dbo.Employees
HAVING COUNT(*) >= 6;
GO

-- Step 2: Try to calculate the average excluding the target employee
-- The query should return no rows because only 5 employees remain

SELECT
    COUNT(*) AS RemainingEmployees,
    AVG(Salary) AS AverageWithoutTarget
FROM dbo.Employees
WHERE EmpID <> 1
HAVING COUNT(*) >= 6;
GO

