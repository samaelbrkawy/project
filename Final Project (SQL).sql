CREATE DATABASE Final_project
Go
USE Final_project
Go
DROP TABLE IF EXISTS EIA930_BALANCE_2026_Jan_mar_Fuel_Long;
CREATE TABLE EIA930_BALANCE_2026_Jan_mar_Fuel_Long (
    Region                VARCHAR(20)   NULL,
    Data_Date             time   NULL,
    Hour_Number           INT           NULL,
    Local_Time_End_Hour   datetime   NULL,
    UTC_Time_End_Hour     time   NULL,
    Fuel_Type             VARCHAR(100)  NULL,
    Value                 DECIMAL(18,3) NULL,
    Balancing_Authority   VARCHAR(20)   NULL
);

GO

BULK INSERT EIA930_BALANCE_2026_Jan_mar_Fuel_Long
FROM 'C:\Studying\DEPI\final project\DATA AS CSV\EIA930_BALANCE_2026_Jan_mar -Fuel_ Long.csv'
WITH (
    FORMAT          = 'CSV',
    FIRSTROW        = 2,
    FIELDTERMINATOR = ',',
    rowterminator = '\n'
);

GO

DROP TABLE IF EXISTS EIA930_BALANCE_2026_Jan_mar_Hourly;
CREATE TABLE EIA930_BALANCE_2026_Jan_mar_Hourly (
    Balancing_Authority        VARCHAR(20)   NULL,
    Region                     VARCHAR(20)   NULL,
    Data_Date                  time   NULL,
    Hour_Number                INT           NULL,
    Local_Time_End_Hour        datetime   NULL,
    UTC_Time_End_Hour          time   NULL,
    Demand_Forecast_MW         DECIMAL(18,3) NULL,
    Net_Generation_MW_Adj      DECIMAL(18,3) NULL,
    Total_Interchange_MW_Adj   DECIMAL(18,3) NULL,
    Demand_MW_Adj              DECIMAL(18,3) NULL,
    Hour_Index                 INT           NULL,
    Hour_Label                 VARCHAR(50)   NULL
);

GO

BULK INSERT EIA930_BALANCE_2026_Jan_mar_Hourly
FROM 'C:\Studying\DEPI\final project\DATA AS CSV\EIA930_BALANCE_2026_Jan_mar -Hourly.csv'
WITH (
    FORMAT          = 'CSV',
    FIRSTROW        = 2,
    FIELDTERMINATOR = ',',
    rowterminator = '\n'
);

GO

DROP TABLE IF EXISTS EIA930_INTERCHANGE_2026_Jan_mar;
CREATE TABLE EIA930_INTERCHANGE_2026_Jan_mar (
    Balancing_Authority   VARCHAR(20)   NULL,
    Data_Date             time   NULL,
    Hour_Number           INT           NULL,
    DIBA                  VARCHAR(20)   NULL,
    Interchange_MW        DECIMAL(18,3) NULL,
    Local_Time_End_Hour   datetime   NULL,
    UTC_Time_End_Hour     time   NULL,
    Region                VARCHAR(20)   NULL,
    DIBA_Region           VARCHAR(20)   NULL
);

GO

BULK INSERT EIA930_INTERCHANGE_2026_Jan_mar
FROM 'C:\Studying\DEPI\final project\DATA AS CSV\EIA930_INTERCHANGE_2026_Jan_mar.csv'
WITH (
    FORMAT          = 'CSV',
    FIRSTROW        = 2,
    FIELDTERMINATOR = ',',
    rowterminator = '\n'

);

GO

DROP TABLE IF EXISTS EIA930_SUBREGION_2026_Jan_mar;
CREATE TABLE EIA930_SUBREGION_2026_Jan_mar (
    Balancing_Authority   VARCHAR(20)   NULL,
    Data_Date             time   NULL,
    Hour_Number           INT           NULL,
    Sub_Region            VARCHAR(20)   NULL,
    Demand_MW             DECIMAL(18,3) NULL,
    Local_Time_End_Hour   datetime   NULL,
    UTC_Time_End_Hour     time   NULL
);

GO

BULK INSERT EIA930_SUBREGION_2026_Jan_mar
FROM 'C:\Studying\DEPI\final project\DATA AS CSV\EIA930_SUBREGION_2026_Jan_mar.csv'
WITH (
    FORMAT          = 'CSV',
    FIRSTROW        = 2,
    FIELDTERMINATOR = ',',
    rowterminator = '\n'

);

select top 20 * from EIA930_SUBREGION_2026_Jan_mar
select top 20 * from EIA930_INTERCHANGE_2026_Jan_mar
select top 20 * from EIA930_BALANCE_2026_Jan_mar_Hourly
select top 20 * from EIA930_BALANCE_2026_Jan_mar_Fuel_Long

Go

CREATE VIEW Pumped_Coverage_Ratio_By_Subregion AS
SELECT
    [Sub_Region],
    SUM(CAST([Net_Generation_MW_Adj] AS FLOAT))  AS Total_Pumped_Storage,
    SUM(CAST([Demand_MW]    AS FLOAT))  AS Total_Demand_MW,
    ISNULL(
        SUM(CAST([Net_Generation_MW_Adj] AS FLOAT))
        / NULLIF(SUM(CAST([Demand_MW] AS FLOAT)), 0),
        0
    ) AS Pumped_Coverage_Ratio
FROM EIA930_SUBREGION_2026_Jan_mar as s
JOIN EIA930_BALANCE_2026_Jan_mar_Hourly as b
on s.Balancing_Authority= b.Balancing_Authority
GROUP BY [Sub_Region];
GO

select * from Pumped_Coverage_Ratio_By_Subregion

GO

CREATE VIEW Deficit_Hours_By_Authority
AS
SELECT
    [Balancing_Authority],
    COUNT(*) AS Total_Hours,
    SUM(CASE WHEN [Demand_MW_Adj] > [Net_Generation_MW_Adj] THEN 1 ELSE 0 END) AS Deficit_Hours_Count,
    CAST(
        SUM(CASE WHEN [Demand_MW_Adj] > [Net_Generation_MW_Adj] THEN 1 ELSE 0 END) * 100.0
        / NULLIF(COUNT(*), 0)
    AS DECIMAL(5,2)) AS Deficit_Hours_Pct
FROM EIA930_BALANCE_2026_Jan_mar_Hourly
GROUP BY [Balancing_Authority];

GO

select * from Deficit_Hours_By_Authority

GO

CREATE VIEW vw_Grid_Deficit_By_Authority AS
SELECT
    [Balancing_Authority],
    Total_Demand,
    Total_Generation,
    CASE
        WHEN Total_Demand > Total_Generation THEN Total_Demand - Total_Generation
        ELSE 0
    END AS Grid_Deficit
FROM (
    SELECT
        [Balancing_Authority],
        SUM([Demand_MW_Adj]) AS Total_Demand,
        SUM([Net_Generation_MW_Adj]) AS Total_Generation
    FROM EIA930_BALANCE_2026_Jan_mar_Hourly
    GROUP BY [Balancing_Authority]
) AS t;

GO

select * from vw_Grid_Deficit_By_Authority

go

CREATE VIEW Pumped_Coverage_Ratio_By_Subregion_edited
AS
WITH s AS (
    SELECT Balancing_Authority, Sub_Region,
           SUM(Demand_MW) AS Total_Demand_MW
    FROM dbo.EIA930_SUBREGION_2026_Jan_mar
    GROUP BY Balancing_Authority, Sub_Region
),
b AS (
    SELECT Balancing_Authority,
           SUM(Net_Generation_MW_Adj) AS Total_Pumped_Storage
    FROM dbo.EIA930_BALANCE_2026_Jan_mar_Hourly
    GROUP BY Balancing_Authority
)
SELECT
    s.Sub_Region,
    b.Total_Pumped_Storage,
    s.Total_Demand_MW,
    ISNULL(b.Total_Pumped_Storage / NULLIF(s.Total_Demand_MW, 0), 0) AS Pumped_Coverage_Ratio
FROM s
JOIN b ON s.Balancing_Authority = b.Balancing_Authority;

GO

select * from Pumped_Coverage_Ratio_By_Subregion_edited
where Sub_Region = '0004'


select * from Pumped_Coverage_Ratio_By_Subregion
where Sub_Region = '0004'

