use ProcureIQ;

-- =====================================
-- SECTION 3: Dimension Table Creation
-- =====================================


--Market dimension table

create table dbo.Dim_Market(

Market_ID int IDENTITY(1,1) Primary Key,
Market_State NVARCHAR(50) NOT NULL,
District NVARCHAR(100) NOT NULL,
Market NVARCHAR(150) NOT NULL,
UNIQUE (Market_State, District, Market)
);

SELECT * FROM dbo.Dim_Market;

--Commodity dimension table

create table dbo.Dim_Commodity(

Commodity_ID int Identity(1,1) Primary Key,
Commodity_Code int Not NUll,
Commodity NVARCHAR(50) NOT NULL,
Variety NVARCHAR(100) NOT NULL,
Grade NVARCHAR(50) NOT NULL,

UNIQUE(Commodity_Code,Commodity,Variety,Grade)
);

SELECT * FROM dbo.Dim_Commodity;

--Date dimension table
CREATE TABLE dbo.Dim_Date (
    Date_ID INT PRIMARY KEY,
    Full_Date DATE NOT NULL UNIQUE,
    Year INT NOT NULL,
    Month INT NOT NULL,
    Month_Name NVARCHAR(15) NOT NULL,
    Quarter INT NOT NULL
);

SELECT * FROM dbo.Dim_Date;

-- =====================================
-- SECTION 4: Fact Table Creation
-- =====================================

CREATE TABLE dbo.Fact_Market_Prices (

    Price_ID	INT	IDENTITY(1,1) Primary Key,
    Date_ID INT  NOT NULL ,
    Market_ID	INT	NOT NULL,
    Commodity_ID	INT	 NOT NULL,
    Min_Price	DECIMAL(18,2)	NOT NULL,
    Max_Price	DECIMAL(18,2)	NOT NULL,
    Modal_Price	DECIMAL(18,2)	NOT NULL,
    Is_Potential_Outlier BIT	NOT NULL,

    Foreign key(Date_ID) references dbo.Dim_Date(Date_ID),
    Foreign key(Market_ID) references dbo.Dim_Market(Market_ID),
    Foreign Key(Commodity_ID) references dbo.Dim_Commodity(Commodity_ID),
    unique(Date_ID, Market_ID,Commodity_ID)
);

SELECT * FROM dbo.Fact_Market_Prices;

-- =====================================
-- SECTION 5: Star Schema Data Loading
-- =====================================

--Loading data into Dim_Market table

INSERT INTO dbo.Dim_Market(Market_State, District, Market)
Select distinct State, District, Market from dbo.Staging_Market_Prices;


select * from dbo.Dim_Market;

Select count(*) as Total_Markets
from dbo.Dim_Market;


--Loading data into Dim_Commodity table
-- Populate Commodity Dimension

INSERT INTO dbo.Dim_Commodity
    (Commodity_Code, Commodity, Variety, Grade)
SELECT DISTINCT Commodity_Code, Commodity, Variety, Grade
FROM dbo.Staging_Market_Prices;


SELECT * FROM dbo.Dim_Commodity;

SELECT COUNT(*) AS Total_Commodity_Combinations
FROM dbo.Dim_Commodity;



--Loading data into  Dim_Date table

DECLARE @StartDate DATE;
DECLARE @EndDate DATE;

SELECT @StartDate = MIN(Arrival_Date),
       @EndDate = MAX(Arrival_Date)
FROM dbo.Staging_Market_Prices;

;WITH DateSeries AS (
    SELECT @StartDate AS Full_Date

    UNION ALL

    SELECT DATEADD(DAY, 1, Full_Date)
    FROM DateSeries
    WHERE Full_Date < @EndDate
)

INSERT INTO dbo.Dim_Date
    (Date_ID, Full_Date, Year, Month, Month_Name, Quarter)

SELECT
    CONVERT(INT, CONVERT(CHAR(8), Full_Date, 112)),
    Full_Date,
    YEAR(Full_Date),
    MONTH(Full_Date),
    DATENAME(MONTH, Full_Date),
    DATEPART(QUARTER, Full_Date)
FROM DateSeries
OPTION (MAXRECURSION 0);


SELECT * FROM dbo.Dim_Date
ORDER BY Full_Date;

SELECT COUNT(*) AS Total_Dates
FROM dbo.Dim_Date;


--Populate Fact_Market_Prices

insert into dbo.Fact_Market_Prices (Commodity_ID, Date_ID,Market_ID,Min_Price,Max_Price,Modal_Price,Is_Potential_Outlier )

SELECT c.Commodity_ID, d.Date_ID, m.Market_ID, s.Min_Price, s.Max_Price, s.Modal_Price, s.Is_Potential_Outlier

from dbo.Staging_Market_Prices as s

inner join dbo.Dim_Commodity as c 
on s.Commodity_Code = c.Commodity_Code AND s.Commodity = c.Commodity AND  s.Variety = c.Variety AND s.Grade = c.Grade

inner join dbo.Dim_Date as d
on s.Arrival_Date = d.Full_Date

inner join dbo.Dim_Market as m
on s.State = m.Market_State AND s.Market = m.Market AND s.District = m.District 


select count(*) as Total_Fact_Records
from dbo.Fact_Market_Prices;


-- =====================================
-- SECTION 6: Relationship Validation
-- =====================================

--Checking orphan records

--for Market
select  f.Market_ID
from dbo.Fact_Market_Prices as f
left join dbo.Dim_Market as m
    on f.Market_ID = m.Market_ID
where m.Market_ID is null

--for Date
select f.Date_ID
from dbo.Fact_Market_Prices as f
left join dbo.Dim_Date as d
    on f.Date_ID = d.Date_ID
where d.Date_ID is null

--for Commodity
select f.Commodity_ID
from dbo.Fact_Market_Prices as f
left join dbo.Dim_Commodity as c
    on f.Commodity_ID = c.Commodity_ID
where c.Commodity_ID is null

--Validate duplicate records in the fact table

select Date_ID, Market_ID , Commodity_ID, count(*)
from dbo.Fact_Market_Prices
group by Date_ID, Market_ID , Commodity_ID
having count(*) >1

--Commodity-wise record reconciliation
SELECT c.Commodity,
       COUNT(*) AS Total_Records
FROM dbo.Fact_Market_Prices AS f
INNER JOIN dbo.Dim_Commodity AS c
    ON f.Commodity_ID = c.Commodity_ID
GROUP BY c.Commodity;

--Price value reconciliation
SELECT s.*
FROM dbo.Staging_Market_Prices AS s

INNER JOIN dbo.Dim_Date AS d
    ON s.Arrival_Date = d.Full_Date

INNER JOIN dbo.Dim_Market AS m
    ON s.State = m.Market_State
    AND s.District = m.District
    AND s.Market = m.Market

INNER JOIN dbo.Dim_Commodity AS c
    ON s.Commodity_Code = c.Commodity_Code
    AND s.Commodity = c.Commodity
    AND s.Variety = c.Variety
    AND s.Grade = c.Grade

LEFT JOIN dbo.Fact_Market_Prices AS f
    ON f.Date_ID = d.Date_ID
    AND f.Market_ID = m.Market_ID
    AND f.Commodity_ID = c.Commodity_ID

WHERE f.Price_ID IS NULL
   OR s.Min_Price <> f.Min_Price
   OR s.Max_Price <> f.Max_Price
   OR s.Modal_Price <> f.Modal_Price
   OR s.Is_Potential_Outlier <> f.Is_Potential_Outlier;

-- =====================================
-- SECTION 7: Business Analysis Queries
-- =====================================

-- most expesive commodity
SELECT 
    c.Commodity,
    COUNT(*) AS Total_Records,
    ROUND(AVG(f.Modal_Price), 2) AS Avg_Price,
    MIN(f.Modal_Price) AS Lowest_Price,
    MAX(f.Modal_Price) AS Highest_Price
FROM dbo.Fact_Market_Prices AS f
INNER JOIN dbo.Dim_Commodity AS c
    ON f.Commodity_ID = c.Commodity_ID
GROUP BY c.Commodity
ORDER BY Avg_Price DESC;

--five markets offer the lowest average prices for each commodity

WITH MarketSummary AS (
    SELECT
        m.District,
        m.Market,
        c.Commodity,
        COUNT(*) AS Total_Records,
        ROUND(AVG(f.Modal_Price), 2) AS Avg_Price
    FROM dbo.Fact_Market_Prices AS f
    INNER JOIN dbo.Dim_Market AS m
        ON f.Market_ID = m.Market_ID
    INNER JOIN dbo.Dim_Commodity AS c
        ON f.Commodity_ID = c.Commodity_ID
    INNER JOIN dbo.Dim_Date AS d
        ON f.Date_ID = d.Date_ID
    WHERE d.Year = 2025
    GROUP BY m.District, m.Market, c.Commodity
    HAVING COUNT(*) >= 30
),
RankedMarkets AS (
    SELECT *,
        ROW_NUMBER() OVER (
            PARTITION BY Commodity
            ORDER BY Avg_Price ASC, District, Market
        ) AS Market_Rank
    FROM MarketSummary
)
SELECT *
FROM RankedMarkets
WHERE Market_Rank <= 5
ORDER BY Commodity, Market_Rank;

--Calculate month-over-month price changes

WITH MonthlyPrices AS (
    SELECT
        c.Commodity,
        d.Year,
        d.Month,
        AVG(f.Modal_Price) AS Avg_Monthly_Price
    FROM dbo.Fact_Market_Prices AS f
    INNER JOIN dbo.Dim_Commodity AS c
        ON f.Commodity_ID = c.Commodity_ID
    INNER JOIN dbo.Dim_Date AS d
        ON f.Date_ID = d.Date_ID
    GROUP BY c.Commodity, d.Year, d.Month
),
PreviousPrices AS (
    SELECT *,
        LAG(Avg_Monthly_Price) OVER (
            PARTITION BY Commodity
            ORDER BY Year, Month
        ) AS Previous_Month_Price
    FROM MonthlyPrices
)
SELECT
    Commodity,
    Year,
    Month,
    ROUND(Avg_Monthly_Price, 2) AS Current_Price,
    ROUND(Previous_Month_Price, 2) AS Previous_Price,

    ROUND(
        (Avg_Monthly_Price - Previous_Month_Price)
        * 100.0 /
        NULLIF(Previous_Month_Price, 0),
        2
    ) AS MoM_Change_Percentage 

FROM PreviousPrices
ORDER BY Commodity, Year, Month;



--Retrieve actual sample records

USE ProcureIQ;

SELECT TOP 10
    State,
    District,
    Market,
    Commodity,
    Variety,
    Grade,
    Arrival_Date,
    Min_Price,
    Max_Price,
    Modal_Price
FROM dbo.Staging_Market_Prices
WHERE Commodity = 'Onion'
ORDER BY Arrival_Date DESC;

--Verify price unit and convert to ₹/kg

SELECT TOP 10
    State,
    District,
    Market,
    Commodity,
    Variety,
    Grade,
    Arrival_Date,

    Min_Price AS Min_Price_Per_Quintal,
    Max_Price AS Max_Price_Per_Quintal,
    Modal_Price AS Modal_Price_Per_Quintal,

    CAST(Min_Price / 100.0 AS DECIMAL(18,2))
        AS Min_Price_Per_Kg,

    CAST(Max_Price / 100.0 AS DECIMAL(18,2))
        AS Max_Price_Per_Kg,

    CAST(Modal_Price / 100.0 AS DECIMAL(18,2))
        AS Modal_Price_Per_Kg

FROM dbo.Staging_Market_Prices
WHERE Commodity = 'Onion'
ORDER BY Arrival_Date DESC;

--Shortlist the three cheapest onion markets
;WITH OnionPrices AS (

    SELECT m.Market_ID, m.District,m.Market,c.Variety, c.Grade,f.Modal_Price,

        PERCENTILE_CONT(0.5)
        WITHIN GROUP (ORDER BY f.Modal_Price)
        OVER (
            PARTITION BY
                m.Market_ID,
                c.Variety,
                c.Grade
        ) AS Median_Price

    FROM dbo.Fact_Market_Prices AS f

    INNER JOIN dbo.Dim_Market AS m
        ON f.Market_ID = m.Market_ID

    INNER JOIN dbo.Dim_Commodity AS c
        ON f.Commodity_ID = c.Commodity_ID

    INNER JOIN dbo.Dim_Date AS d
        ON f.Date_ID = d.Date_ID

    WHERE c.Commodity = 'Onion'
      AND d.Year = 2025
),

MarketSummary AS (

    SELECT
        Market_ID,District, Market,Variety,Grade,

        COUNT(*) AS Total_Records,

        AVG(Modal_Price) AS Avg_Price_Per_Quintal,

        MAX(Median_Price) AS Median_Price_Per_Quintal

    FROM OnionPrices

    GROUP BY Market_ID, District,Market, Variety, Grade

    HAVING COUNT(*) >= 30
),

RankedMarkets AS (

    SELECT *,
        ROW_NUMBER() OVER (
            PARTITION BY Variety, Grade
            ORDER BY
                Median_Price_Per_Quintal ASC,
                Avg_Price_Per_Quintal ASC,
                Market
        ) AS Market_Rank

    FROM MarketSummary
)

SELECT Market_Rank,District,Market,Variety,Grade, Total_Records,

    ROUND(Avg_Price_Per_Quintal, 2)
        AS Avg_Price_Per_Quintal,

    ROUND(Median_Price_Per_Quintal, 2)
        AS Median_Price_Per_Quintal,

    ROUND(Median_Price_Per_Quintal / 100.0, 2)
        AS Median_Price_Per_Kg

FROM RankedMarkets
WHERE Market_Rank <= 3
ORDER BY Variety, Grade, Market_Rank;


--procurement comparison view


USE ProcureIQ;
GO

CREATE OR ALTER VIEW dbo.vw_Onion_Procurement_Comparison
AS

WITH Assumptions AS (

    SELECT
        CAST(1000.00 AS DECIMAL(18,2))
            AS Purchase_Qty_Kg,

        CAST(10.00 AS DECIMAL(5,2))
            AS Wastage_Percentage
),

OnionPrices AS (

    SELECT
        m.Market_ID,
        m.District,
        m.Market,
        c.Variety,
        c.Grade,
        f.Modal_Price,

        PERCENTILE_CONT(0.5)
        WITHIN GROUP (ORDER BY f.Modal_Price)
        OVER (
            PARTITION BY
                m.Market_ID,
                c.Variety,
                c.Grade
        ) AS Median_Price

    FROM dbo.Fact_Market_Prices AS f

    INNER JOIN dbo.Dim_Market AS m
        ON f.Market_ID = m.Market_ID

    INNER JOIN dbo.Dim_Commodity AS c
        ON f.Commodity_ID = c.Commodity_ID

    INNER JOIN dbo.Dim_Date AS d
        ON f.Date_ID = d.Date_ID

    WHERE c.Commodity = 'Onion'
      AND d.Year = 2025
),

MarketSummary AS (

    SELECT
        Market_ID,
        District,
        Market,
        Variety,
        Grade,
        COUNT(*) AS Total_Records,

        CAST(AVG(Modal_Price) AS DECIMAL(18,2))
            AS Avg_Price_Per_Quintal,

        CAST(MAX(Median_Price) AS DECIMAL(18,2))
            AS Median_Price_Per_Quintal

    FROM OnionPrices

    GROUP BY
        Market_ID,
        District,
        Market,
        Variety,
        Grade

    HAVING COUNT(*) >= 30
),

RankedMarkets AS (

    SELECT *,
        ROW_NUMBER() OVER (
            PARTITION BY Variety, Grade
            ORDER BY
                Median_Price_Per_Quintal,
                Avg_Price_Per_Quintal,
                Market
        ) AS Market_Rank

    FROM MarketSummary
),

ShortlistedMarkets AS (

    SELECT *
    FROM RankedMarkets
    WHERE Market_Rank <= 3
),

CostComponents AS (

    SELECT
        s.Market_ID,
        s.District,
        s.Market,
        s.Variety,
        s.Grade,
        s.Market_Rank,
        s.Total_Records,

        s.Avg_Price_Per_Quintal,
        s.Median_Price_Per_Quintal,

        a.Purchase_Qty_Kg,
        a.Wastage_Percentage,

        CAST(
            s.Median_Price_Per_Quintal / 100.0
            AS DECIMAL(18,2)
        ) AS Price_Per_Kg,

        CAST(
            a.Purchase_Qty_Kg *
            (s.Median_Price_Per_Quintal / 100.0)
            AS DECIMAL(18,2)
        ) AS Total_Purchase_Cost,

        CAST(
            a.Purchase_Qty_Kg *
            (a.Wastage_Percentage / 100.0)
            AS DECIMAL(18,2)
        ) AS Wastage_Qty_Kg,

        CAST(
            a.Purchase_Qty_Kg *
            (1 - a.Wastage_Percentage / 100.0)
            AS DECIMAL(18,2)
        ) AS Saleable_Qty_Kg

    FROM ShortlistedMarkets AS s
    CROSS JOIN Assumptions AS a
),

EffectiveCosts AS (

    SELECT *,
        CAST(
            Total_Purchase_Cost /
            NULLIF(Saleable_Qty_Kg, 0)
            AS DECIMAL(18,2)
        ) AS Wastage_Adjusted_Mandi_Cost_Per_Kg

    FROM CostComponents
),

Benchmarks AS (

    SELECT *,
        MAX(Total_Purchase_Cost) OVER (
            PARTITION BY Variety, Grade
        ) AS Highest_Purchase_Cost,

        LEAD(Total_Purchase_Cost) OVER (
            PARTITION BY Variety, Grade
            ORDER BY Market_Rank
        ) AS Next_Higher_Market_Cost

    FROM EffectiveCosts
)

SELECT
    Market_ID,
    District,
    Market,
    Variety,
    Grade,
    Market_Rank,
    Total_Records,

    Avg_Price_Per_Quintal,
    Median_Price_Per_Quintal,
    Price_Per_Kg,

    Purchase_Qty_Kg,
    Total_Purchase_Cost,

    Wastage_Percentage,
    Wastage_Qty_Kg,
    Saleable_Qty_Kg,

    Wastage_Adjusted_Mandi_Cost_Per_Kg,

    CAST(
        Highest_Purchase_Cost - Total_Purchase_Cost
        AS DECIMAL(18,2)
    ) AS Estimated_Savings_Rs,

    CAST(
        (Highest_Purchase_Cost - Total_Purchase_Cost)
        * 100.0 /
        NULLIF(Highest_Purchase_Cost, 0)
        AS DECIMAL(18,2)
    ) AS Estimated_Savings_Percentage,

    CAST(
        Next_Higher_Market_Cost - Total_Purchase_Cost
        AS DECIMAL(18,2)
    ) AS Break_Even_Additional_Freight_Rs

FROM Benchmarks;



USE ProcureIQ;
GO

SELECT TOP 10 *
FROM dbo.vw_Onion_Procurement_Comparison;
------

GO

--Display procurement results
SELECT *
FROM dbo.vw_Onion_Procurement_Comparison
ORDER BY Variety, Grade, Market_Rank;




--checking rrcords returned by view
SELECT COUNT(*) AS Total_Shortlisted_Market_Records
FROM dbo.vw_Onion_Procurement_Comparison;


--Onion Daily Price Analysis
GO
CREATE OR ALTER VIEW dbo.vw_Onion_Daily_Prices
AS
SELECT
    f.Market_ID,
    f.Date_ID,
    f.Commodity_ID,
    AVG(CAST(f.Modal_Price AS DECIMAL(18,2))) AS Daily_Modal_Price
FROM dbo.Fact_Market_Prices f
JOIN dbo.Dim_Commodity c
    ON f.Commodity_ID = c.Commodity_ID
WHERE c.Commodity = 'Onion'
GROUP BY
    f.Market_ID,
    f.Date_ID,
    f.Commodity_ID;


   

EXEC sp_helptext 'dbo.vw_Onion_Procurement_Comparison';


SELECT
    @@SERVERNAME AS Server_Name,
    SERVERPROPERTY('ServerName') AS Full_Server_Name,
    SERVERPROPERTY('InstanceName') AS Instance_Name;