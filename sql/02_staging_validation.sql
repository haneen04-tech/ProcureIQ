USE ProcureIQ;

EXEC sp_help 'dbo.Staging_Market_Prices';

-- =====================================
-- SECTION 2: Staging Data Validation
-- =====================================

-- Check records containing NULL values

SELECT COUNT(*) AS Null_Count
FROM dbo.Staging_Market_Prices
WHERE State IS NULL
   OR District IS NULL
   OR Market IS NULL
   OR Commodity IS NULL
   OR Variety IS NULL
   OR Grade IS NULL
   OR Arrival_Date IS NULL
   OR Min_Price IS NULL
   OR Max_Price IS NULL
   OR Modal_Price IS NULL
   OR Commodity_Code IS NULL
   OR Is_Potential_Outlier IS NULL;

   select * from dbo.Staging_Market_Prices  -- Validate price relationships
   where Min_Price > Modal_Price OR Modal_Price> Max_Price ;

   select * from dbo.Staging_Market_Prices -- Validate non-positive prices
   where Min_Price<= 0 OR Max_Price <= 0 or Modal_Price <= 0;

   select Commodity, count(*) as Commodity_wise_count   --Commodity-wise record count
   from dbo.Staging_Market_Prices
   group by Commodity;

   select Is_Potential_Outlier, count(Is_Potential_Outlier) as Count_IsPotentialOutlier
   from dbo.Staging_Market_Prices
   group by Is_Potential_Outlier;


