create database ProcureIQ;
use ProcureIQ;

SELECT DB_NAME() AS Current_Database;

select top 5 * from dbo.Staging_Market_Prices;

select count(*) as Total_Records from dbo.Staging_Market_Prices;