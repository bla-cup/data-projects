
USE DatabaseteamDB;
GO

-- Step 1: Calculate the average salary of all employees

SELECT
    COUNT(*) AS TotalEmployees,
    AVG(Salary) AS AverageSalary
FROM dbo.Employees;
GO

-- Step 2: Calculate the average salary excluding the target employee
-- Here, the target employee is EmpID = 1

SELECT
    COUNT(*) AS RemainingEmployees,
    AVG(Salary) AS AverageWithoutTarget
FROM dbo.Employees
WHERE EmpID <> 1;
GO

-- Step 3: Infer the target employee's salary

WITH AllEmployees AS
(
    SELECT
        COUNT(*) AS N,
        AVG(Salary) AS AvgAll
    FROM dbo.Employees
),
RemainingEmployees AS
(
    SELECT
        COUNT(*) AS RemainingCount,
        AVG(Salary) AS AvgRemaining
    FROM dbo.Employees
    WHERE EmpID <> 1
)
SELECT
    N * AvgAll - RemainingCount * AvgRemaining
        AS InferredTargetSalary
FROM AllEmployees
CROSS JOIN RemainingEmployees;
GO

