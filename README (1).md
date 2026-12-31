# ProcureIQ \| Agricultural Market Intelligence & Onion Procurement Analysis

**ProcureIQ is an end-to-end data analytics project that turns
historical Maharashtra mandi prices into market intelligence and a
scenario-based onion procurement comparison.** It combines Python-based
data preparation, exploratory analysis, a SQL Server star schema and a
two-page Power BI report to help users compare prices and evaluate
wastage-adjusted mandi costs.

The analysis covers **Onion, Potato and Tomato** records from **1
January 2024 to 20 April 2026**.

## Dashboard Preview

### 1. Market Intelligence

![ProcureIQ Market Intelligence
Dashboard](screenshots/Procure_IQ_Dashboard1.webp)

Compare historical prices across commodities, districts and markets. The
report includes median and average price KPIs, a monthly average-price
trend, commodity-level price comparison and a table of the 10 lowest
average-price markets.

### 2. Onion Procurement Analysis

![ProcureIQ Onion Procurement
Dashboard](screenshots/Procure_IQ_Dashboard2.webp)

Compare shortlisted onion markets within the selected date range,
variety and grade. The report presents purchase cost, assumed wastage,
saleable quantity, wastage-adjusted mandi cost, estimated savings and
modelled additional-freight headroom.

[Open the Power BI report](dashboard/Procure_IQ_Dashboard_new.pbix)

> The screenshot paths above assume the images are saved in
> `screenshots/` and the `.pbix` file is saved in `dashboard/`. Adjust
> the relative paths if your repository uses different locations.

------------------------------------------------------------------------

## Business Problem

A buyer comparing agricultural wholesale markets cannot make a sound
sourcing decision from the quoted modal price alone. Prices differ by
market, commodity, variety and grade. Historical price observations can
also contain unusually high or low values, while a portion of a
purchased lot may not remain saleable.

ProcureIQ addresses two connected analytical questions:

1.  **Market intelligence:** How have mandi prices varied across
    commodities, markets and time, and how sensitive are average-price
    comparisons to unusual observations?
2.  **Onion procurement:** Among comparable market options, which
    shortlisted market has the lower modelled mandi cost per saleable
    kilogram after applying a stated wastage assumption, and how much
    additional freight could that cost difference absorb?

The project is a **historical decision-support analysis**. It does not
execute purchases, use live mandi feeds or verify actual procurement
savings.

## Executive Findings

  -----------------------------------------------------------------------
  Analysis                            Finding
  ----------------------------------- -----------------------------------
  Dataset coverage                    67,773 extracted records; 67,768
                                      records in the final cleaned
                                      dataset

  Geographic and commodity scope      Maharashtra; Onion, Potato and
                                      Tomato; 218 distinct market names
                                      in the cleaned data

  Outlier handling                    2,016 potential outliers flagged
                                      using commodity-wise IQR bounds and
                                      retained in the cleaned dataset

  Outlier sensitivity                 Mean-price difference between all
                                      retained observations and
                                      observations excluding flagged
                                      outliers: Tomato 8.31%, Onion
                                      5.28%, Potato 0.27%

  Price dispersion                    CV of pooled observed modal prices:
                                      Tomato 61.97%, Onion 54.52%, Potato
                                      32.93%

  Seasonal pattern                    In the combined 2024--2025 monthly
                                      analysis, the lowest average-price
                                      month was April for Onion and
                                      Tomato, and February for Potato

  Procurement scenario                The report models a 1,000 kg onion
                                      purchase with 10% assumed wastage,
                                      leaving 900 kg saleable quantity
  -----------------------------------------------------------------------

### Commodity-level results

  -----------------------------------------------------------------------------------
  Commodity         Cleaned   CV of modal          Mean Lowest average Highest
                    records        prices    difference month          average month
                                                  after (2024--2025)   (2024--2025)
                                              excluding                
                                                flagged                
                                               outliers                
  ----------- ------------- ------------- ------------- -------------- --------------
  Onion              32,459        54.52%         5.28% April          November

  Potato             14,117        32.93%         0.27% February       November

  Tomato             21,192        61.97%         8.31% April          July
  -----------------------------------------------------------------------------------

**How to read these measures**

-   **CV (coefficient of variation):** calculated as the standard
    deviation of observed modal prices divided by their mean, multiplied
    by 100. It describes dispersion across the pooled observations for
    each commodity; it is not a time-series-only volatility measure.
-   **Outlier sensitivity:** the percentage difference is calculated by
    comparing the mean using all retained records with the mean after
    excluding records flagged by the IQR rule. Flagged observations are
    not automatically treated as erroneous.
-   **Seasonal pattern:** monthly averages are calculated using
    observations from 2024 and 2025 together. These historical patterns
    are descriptive; they do not establish causes or guarantee future
    price movements.

## Data Source and Scope

The extraction notebook reads yearly Parquet files for 2024, 2025 and
2026 from the Hugging Face dataset:

-   [Hugging Face: India Mandi Daily Commodity Prices
    (2001--2026)](https://huggingface.co/datasets/DHIVAKARNAIDUSUNKARI/mandi-india-daily-prices-2001-2026)
-   The dataset card attributes the original market-price data to
    **AGMARKNET, Ministry of Agriculture and Farmers Welfare, Government
    of India**, and identifies the [data.gov.in variety-wise daily
    market prices
    resource](https://data.gov.in/resource/variety-wise-daily-market-prices-data-commodity)
    as the original source.
-   The dataset card identifies the original-data licence as [Government
    Open Data License -- India
    (GODL-India)](https://www.data.gov.in/Godl).

The project extracts Maharashtra observations for Onion, Potato and
Tomato. The source fields used include State, District, Market,
Commodity, Variety, Grade, Arrival_Date, Min_Price, Max_Price,
Modal_Price and Commodity_Code.

**Data scope limitation:** the dataset used here contains price
observations, not daily arrivals quantity. The project therefore does
not calculate market share, traded volume or quantity-based market
liquidity.

## Project Workflow

``` text
Hugging Face Parquet data
          |
          v
01_data_understanding.ipynb
Extraction, profiling and initial investigation
          |
          v
01_clean_data.py
Five investigated records excluded
IQR potential-outlier flag added
          |
          v
market_cleaned.csv + excluded_records.csv
          |
          v
SQL Server
Staging_Market_Prices
          |
          v
Dim_Date + Dim_Market + Dim_Commodity
          |
          v
Fact_Market_Prices
          |
          v
SQL analysis queries and procurement views
          |
          v
Power BI report
Market Intelligence + Onion Procurement Analysis
```

## Data Preparation and Quality Checks

The extraction notebook reads the 2024, 2025 and 2026 yearly Parquet
files and filters the data to Maharashtra and the three selected
commodities.

The cleaning workflow in `01_clean_data.py`:

1.  Checks that the expected raw dataset contains 67,773 records and
    parses `Arrival_Date`.
2.  Verifies five specifically investigated records against their
    expected market, commodity, date and modal-price values.
3.  Excludes those five records and preserves them in
    `excluded_records.csv` with their original row indexes.
4.  Calculates IQR bounds separately for each commodity and flags
    potential outliers using `Is_Potential_Outlier`.
5.  Retains the flagged observations in the cleaned dataset rather than
    deleting them automatically.
6.  Trims leading and trailing whitespace from categorical columns.
7.  Validates missing values, exact duplicates, non-positive prices,
    minimum/modal/maximum price relationships and business-key
    duplicates.
8.  Exports `market_cleaned.csv` and `excluded_records.csv`.

### Cleaning summary

  Check                                                 Result
  --------------------------------------------------- --------
  Raw extracted records                                 67,773
  Investigated records excluded                              5
  Final cleaned records                                 67,768
  Potential outliers flagged and retained                2,016
  Missing values in final cleaned data                       0
  Exact duplicate rows                                       0
  Non-positive price records                                 0
  Invalid minimum/modal/maximum price relationships          0
  Business-key duplicates                                    0

The five excluded observations are documented in the audit CSV. They
should be understood as investigated exclusions, not automatically
labelled as confirmed data-entry errors. The IQR flag identifies
statistical potential outliers; it does not establish that a record is
incorrect.

## Exploratory Data Analysis

`02_exploratory_data_analysis.ipynb` examines:

-   Commodity-wise record counts, mean, median, minimum, maximum and
    standard deviation.
-   Average-versus-median price comparisons.
-   Modal-price distributions by commodity.
-   Monthly average-price trends.
-   Combined 2024--2025 monthly price patterns.
-   2025 market-level mean, median and observation counts.
-   Economical onion markets with at least 30 observations.
-   Coefficient of variation by commodity.
-   District-wise price summaries.
-   Mean-price sensitivity with and without IQR-flagged observations.
-   Lowest- and highest-average-price months by commodity.

The analysis uses historical observations. It does not train a
forecasting model or claim that historical monthly patterns will repeat.

## SQL Server Data Model

The SQL scripts implement a star-schema structure.

  -----------------------------------------------------------------------
  Table                               Role
  ----------------------------------- -----------------------------------
  `Staging_Market_Prices`             Imported cleaned source records
                                      used for validation and
                                      transformation

  `Dim_Date`                          Date attributes including full
                                      date, year, month, month name and
                                      quarter

  `Dim_Market`                        State, district and market
                                      attributes

  `Dim_Commodity`                     Commodity code, commodity, variety
                                      and grade

  `Fact_Market_Prices`                Minimum, maximum and modal prices
                                      with date, market and commodity
                                      keys, plus the potential-outlier
                                      flag
  -----------------------------------------------------------------------

The fact table uses foreign keys to connect to the three dimensions and
a unique constraint on the date, market and commodity combination.

### SQL analysis implemented

The SQL work includes:

-   Staging-data checks for nulls and invalid price relationships.
-   Dimension and fact table creation and population.
-   Orphan-record, duplicate-key and staging-to-fact reconciliation
    checks.
-   Commodity-level average, minimum and maximum price summaries.
-   2025 market comparisons with a minimum of 30 observations.
-   Month-over-month price change calculations using `LAG()`.
-   Onion market comparisons using `PERCENTILE_CONT()` to calculate
    median modal prices.
-   `vw_Onion_Procurement_Comparison` for shortlisted onion-market cost
    and savings calculations.
-   `vw_Onion_Daily_Prices` for daily onion modal-price aggregation by
    market and date.

## Onion Procurement Methodology

The procurement analysis is restricted to **Onion records from 2025**
and compares markets within matching **Variety and Grade** groups.

### Shortlisting logic

1.  Calculate the median modal price for each market-variety-grade
    group.
2.  Calculate the average modal price and observation count for the same
    group.
3.  Retain groups with at least 30 observations.
4.  Rank markets within each variety-grade group using median price in
    ascending order, with average price and market name as tie-breakers.
5.  Retain up to the first three ranked markets in each group.

The 30-observation condition is a minimum historical-record threshold.
It is not proof of traded-volume liquidity because arrival quantities
are not available in the dataset.

### Scenario assumptions

  Parameter                        Value
  --------------------------- ----------
  Assumed purchase quantity     1,000 kg
  Assumed wastage                    10%
  Wastage quantity                100 kg
  Saleable quantity               900 kg

### Cost calculations

The source modal-price values are treated as ₹/quintal in the SQL
analysis and converted to ₹/kg by dividing by 100.

**1. Price per kg**

``` text
Median modal price per quintal / 100
```

**2. Total purchase cost**

``` text
Price per kg × 1,000 kg
```

**3. Saleable quantity**

``` text
1,000 × (1 - 10 / 100) = 900 kg
```

**4. Wastage-adjusted mandi cost per saleable kg**

``` text
Total purchase cost / Saleable quantity
```

**5. Estimated savings**

``` text
Highest purchase cost among shortlisted markets
- Current market purchase cost
```

**6. Break-even additional freight**

The SQL view uses `LEAD()` to compare a shortlisted market's purchase
cost with the next-ranked market's purchase cost within the same
variety-grade group. This produces a modelled cost difference that can
be treated as additional-freight headroom for that comparison.

These are scenario calculations, not actual landed costs. The model
excludes quoted transport charges, loading, unloading, packaging and
mandi fees.

### Example visible in the Power BI procurement screenshot

For the displayed **2025, White variety, Local grade** selection:

  Metric                                    Nagpur   Hingna
  --------------------------------------- -------- --------
  Median-based price shown (₹/kg)            14.00    20.00
  Purchase cost (₹)                         14,000   20,000
  Assumed wastage                              10%      10%
  Wastage-adjusted cost (₹/saleable kg)      15.56    22.22
  Estimated savings (₹)                      6,000        0
  Estimated savings (%)                        30%       0%
  Trading-day observations shown               168       40
  Price dispersion shown (%)                23.79%   22.66%

Under these displayed assumptions, Nagpur has the lower modelled
wastage-adjusted mandi cost. The ₹6,000 difference is not a verified
freight quote or realized saving; it is a scenario-based comparison
against the other shortlisted market shown.

## Power BI Report

### Page 1 --- Market Intelligence

The first page provides a multi-commodity view with:

-   Commodity, district and market slicers.
-   Historical date-range selection.
-   Median modal price per kg.
-   Monthly price-volatility KPI.
-   Active-market count.
-   Average price and average price excluding outliers.
-   Monthly average-price trend by commodity.
-   Average-price comparison across Onion, Potato and Tomato.
-   Ten lowest average-price markets.

### Page 2 --- Onion Procurement Analysis

The second page focuses on the procurement scenario with:

-   Date-range, variety and grade filters.
-   Best-market effective-cost KPI.
-   Maximum estimated savings in rupees and percentage.
-   Assumed order-size KPI.
-   Shortlisted market comparison table.
-   Purchase cost, wastage, adjusted mandi cost, savings and
    additional-freight comparison.
-   Recorded trading-day observations and price-dispersion comparison.
-   Market-wise estimated savings and wastage-adjusted cost charts.

## Business Interpretation

The analysis supports the following decision guidelines:

1.  **Compare median prices alongside averages.** The
    outlier-sensitivity analysis shows that average prices can change
    when IQR-flagged observations are excluded.
2.  **Compare like with like.** Evaluate onion markets within the same
    variety and grade rather than comparing different product segments.
3.  **Evaluate saleable-unit cost, not just quoted price.** Apply the
    same wastage assumption to each shortlisted market before comparing
    mandi costs.
4.  **Check freight before choosing a market.** Compare actual transport
    quotations with the modelled additional-freight headroom; the
    dashboard does not contain live freight rates.
5.  **Use historical seasonal patterns as context, not forecasts.**
    Recheck current market prices and availability before acting on
    historical monthly averages.

## Limitations

-   **Historical data:** the analysis covers 1 January 2024 to 20 April
    2026; it is not a live market-monitoring system.
-   **No arrivals quantity:** the dataset does not provide daily traded
    or arrival volumes, so the analysis cannot establish market depth or
    volume-based liquidity.
-   **No actual logistics costs:** freight, loading, unloading,
    packaging and mandi fees are excluded from the procurement
    calculation.
-   **Assumed wastage:** the 10% wastage rate is a scenario input, not a
    measured market-specific loss rate.
-   **Fixed purchase quantity:** the displayed procurement scenario uses
    1,000 kg; results will differ under other order sizes or wastage
    rates.
-   **No realized savings validation:** savings and freight headroom are
    calculated estimates based on the selected historical records and
    assumptions.
-   **No forecasting:** monthly patterns and price-dispersion measures
    are descriptive, not predictive.
-   **Source-data dependency:** completeness and accuracy depend on the
    underlying AGMARKNET records and the compiled dataset used for
    extraction.

## Repository Contents

The following are the project files reviewed for this documentation.
Folder names in the links below should match the actual repository
layout.

``` text
ProcureIQ/
├── notebooks/
│   ├── 01_data_understanding.ipynb
│   └── 02_exploratory_data_analysis.ipynb
├── scripts/
│   └── 01_clean_data.py
├── sql/
│   ├── 01_database_creation.sql
│   ├── 2_staging_validation.sql
│   └── 03_dimension_tables.sql
├── data/
│   ├── raw/                 # Generated locally; excluded by .gitignore
│   └── cleaned/             # Generated locally; mostly excluded by .gitignore
├── dashboard/
│   └── Procure_IQ_Dashboard_new.pbix
├── screenshots/
│   ├── Procure_IQ_Dashboard1.webp
│   └── Procure_IQ_Dashboard2.webp
├── requirements.txt
├── .gitignore
└── README.md
```

The raw and cleaned datasets are excluded by the supplied `.gitignore`,
except for `data/cleaned/excluded_records.csv`. Do not assume the CSVs
are present in a fresh clone; regenerate them using the notebooks and
cleaning script.

## Run the Project

### Prerequisites

-   Python and the packages listed in `requirements.txt`.
-   SQL Server and SQL Server Management Studio (SSMS).
-   Power BI Desktop.
-   Access to the Hugging Face dataset used by the extraction notebook.

### 1. Clone the repository and install Python dependencies

``` bash
git clone <YOUR_REPOSITORY_URL>
cd ProcureIQ

python -m venv .venv
```

Activate the environment:

**Windows PowerShell**

``` powershell
.venv\Scripts\Activate.ps1
```

**macOS / Linux**

``` bash
source .venv/bin/activate
```

Install dependencies:

``` bash
python -m pip install -r requirements.txt
```

### 2. Extract and profile the data

Open and run:

``` text
notebooks/01_data_understanding.ipynb
```

The notebook reads the 2024, 2025 and 2026 Parquet files from the
Hugging Face dataset, filters Maharashtra records for Onion, Potato and
Tomato, and exports:

``` text
data/raw/mandi_historical_2024_2026.csv
```

### 3. Clean and validate the data

Run from the repository root:

``` bash
python scripts/01_clean_data.py
```

The script expects the raw CSV at the path above and exports:

``` text
data/cleaned/market_cleaned.csv
data/cleaned/excluded_records.csv
```

### 4. Run the exploratory analysis

Open and run:

``` text
notebooks/02_exploratory_data_analysis.ipynb
```

### 5. Build the SQL Server model

1.  Open `sql/01_database_creation.sql` in SSMS and create the
    `ProcureIQ` database.
2.  Import `data/cleaned/market_cleaned.csv` into SQL Server as
    `dbo.Staging_Market_Prices`, mapping the columns to suitable SQL
    data types.
3.  The supplied database-creation script contains staging-table
    verification queries. Run those after the staging table has been
    imported, or defer those verification queries until then.
4.  Run `sql/2_staging_validation.sql`.
5.  Run `sql/03_dimension_tables.sql` to create and populate the
    dimensions and fact table, run the included analytical queries, and
    create the onion procurement and daily-price views.

The SQL scripts are intended for a fresh database setup. Review the
table-creation statements before rerunning them against an already
populated database.

### 6. Open the Power BI report

Open:

``` text
dashboard/Procure_IQ_Dashboard_new.pbix
```

Connect or refresh the report against the SQL Server database used for
the project. The exact server and database connection settings depend on
the local SQL Server instance.

## Tools and Technologies

-   **Python:** Pandas, NumPy
-   **Data analysis:** Jupyter Notebook, Matplotlib, Seaborn
-   **Data access:** Hugging Face Datasets, Hugging Face Hub, PyArrow
-   **Database:** Microsoft SQL Server, T-SQL
-   **Data modelling:** Star schema, fact and dimension tables
-   **SQL analytics:** CTEs, joins, aggregate functions,
    `PERCENTILE_CONT()`, `ROW_NUMBER()`, `LAG()` and `LEAD()`
-   **Reporting:** Microsoft Power BI

## Attribution

The project uses the Hugging Face dataset [India Mandi Daily Commodity
Prices
(2001--2026)](https://huggingface.co/datasets/DHIVAKARNAIDUSUNKARI/mandi-india-daily-prices-2001-2026),
which attributes the original market-price data to AGMARKNET, Ministry
of Agriculture and Farmers Welfare, Government of India, and references
the [data.gov.in variety-wise daily market prices
resource](https://data.gov.in/resource/variety-wise-daily-market-prices-data-commodity).

The Hugging Face dataset card identifies the original data licence as
[Government Open Data License -- India](https://www.data.gov.in/Godl).
Refer to the source dataset card and licence terms when redistributing
source data.

**Disclaimer:** ProcureIQ is an independent educational analytics
project. It is not affiliated with or endorsed by AGMARKNET or the
Government of India. Procurement savings and additional-freight figures
are historical scenario estimates under the assumptions documented
above; they are not guarantees or records of realized savings.
