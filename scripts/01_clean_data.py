# Import required libraries
import pandas as pd
import numpy as np
from pathlib import Path


# Define project directory
BASE_DIR = Path(__file__).resolve().parent.parent

# Define input and output paths
RAW_FILE = BASE_DIR / "data" / "raw" / "mandi_historical_2024_2026.csv"

CLEANED_DIR = BASE_DIR / "data" / "cleaned"

CLEANED_FILE = CLEANED_DIR / "market_cleaned.csv"
EXCLUDED_FILE = CLEANED_DIR / "excluded_records.csv"

# Load raw dataset
if not RAW_FILE.exists():
    raise FileNotFoundError(f"Raw dataset not found: {RAW_FILE}")

df = pd.read_csv(RAW_FILE)

# Store original record count
original_rows = len(df)

# Convert Arrival_Date into datetime format
df["Arrival_Date"] = pd.to_datetime(
    df["Arrival_Date"],
    errors="raise"
)

print("Original records:", original_rows)
print("Dataset shape:", df.shape)
print("Date range:", df["Arrival_Date"].min(), "to", df["Arrival_Date"].max())

# Step 3: Data cleaning and outlier detection

# Ensure this is the same original dataset used in the notebook
if len(df) != 67773:
    raise ValueError(
        "Unexpected raw dataset size. Review the row-based exclusions "
        "before continuing."
    )

# Five records investigated and excluded in the original notebook
expected_exclusions = {
    28276: {
        "Market": "Kalvan",
        "Commodity": "Onion",
        "Arrival_Date": "2024-12-23",
        "Modal_Price": 917588483.0
    },
    27629: {
        "Market": "Ratnagiri (Nachane)",
        "Commodity": "Tomato",
        "Arrival_Date": "2024-10-14",
        "Modal_Price": 45000.0
    },
    64490: {
        "Market": "Junnar (Alephata)",
        "Commodity": "Onion",
        "Arrival_Date": "2025-08-19",
        "Modal_Price": 25000.0
    },
    20449: {
        "Market": "Pune",
        "Commodity": "Potato",
        "Arrival_Date": "2024-02-18",
        "Modal_Price": 16000.0
    },
    54591: {
        "Market": "Ramtek",
        "Commodity": "Tomato",
        "Arrival_Date": "2025-04-16",
        "Modal_Price": 7.0
    }
}

# Verify that the original row indexes still refer to the same records
for row_index, expected in expected_exclusions.items():

    actual = df.loc[row_index]

    for column, expected_value in expected.items():

        actual_value = actual[column]

        if column == "Arrival_Date":
            actual_value = actual_value.strftime("%Y-%m-%d")

        if actual_value != expected_value:
            raise ValueError(
                f"Record at index {row_index} does not match "
                f"the expected exclusion. Check the raw dataset."
            )

# Preserve all five excluded records for auditing
excluded_records = df.loc[list(expected_exclusions)].copy()

# Remove the first two investigated records
new_df = df.drop(index=[28276, 27629]).copy()


# Step 4: Identify potential outliers using IQR

PotentialOutliers_list = []

for commodity in new_df["Commodity"].unique():

    commodity_df = new_df.loc[
        new_df["Commodity"] == commodity
    ]

    Q1, Q3 = commodity_df["Modal_Price"].quantile([0.25, 0.75])

    IQR = Q3 - Q1

    lowerBound = Q1 - (1.5 * IQR)
    upperBound = Q3 + (1.5 * IQR)

    potential_outliers = commodity_df.loc[
        (commodity_df["Modal_Price"] < lowerBound) |
        (commodity_df["Modal_Price"] > upperBound)
    ]

    print(commodity, "potential outliers:", len(potential_outliers))

    PotentialOutliers_list.append(potential_outliers)


# Combine potential outliers from all commodities
all_outliers = pd.concat(PotentialOutliers_list)

print("Total potential outliers before final exclusions:", len(all_outliers))


# Remove the remaining three investigated records
new_df = new_df.drop(
    index=[64490, 20449, 54591]
).copy()


# Flag potential outliers without removing them
new_df["Is_Potential_Outlier"] = new_df.index.isin(
    all_outliers.index
)

print("Final cleaned records:", len(new_df))
print("Flagged outliers:", new_df["Is_Potential_Outlier"].sum())

# Step 4: Remove leading and trailing whitespace

categorical_cols = [
    "State",
    "District",
    "Market",
    "Commodity",
    "Variety",
    "Grade"
]

for col in categorical_cols:

    count = (new_df[col] != new_df[col].str.strip()).sum()

    print(col, "Whitespace issues:", count)

    new_df[col] = new_df[col].str.strip()


    # Step 5: Final data quality validation

print("\n---------- FINAL DATA VALIDATION ----------")

print("Total records:", new_df.shape[0])

print("Missing values:", new_df.isnull().sum().sum())

print("Duplicate records:", new_df.duplicated().sum())

# Check invalid prices
invalid_prices = (
    (new_df["Min_Price"] <= 0) |
    (new_df["Modal_Price"] <= 0) |
    (new_df["Max_Price"] <= 0)
).sum()

print("Invalid prices:", invalid_prices)

# Check price relationships
invalid_relationships = (
    (new_df["Min_Price"] > new_df["Modal_Price"]) |
    (new_df["Modal_Price"] > new_df["Max_Price"])
).sum()

print("Invalid price relationships:", invalid_relationships)

# Check business-level duplicates
business_key = [
    "State",
    "District",
    "Market",
    "Commodity",
    "Variety",
    "Grade",
    "Arrival_Date"
]

business_duplicates = new_df.duplicated(
    subset=business_key
).sum()

print("Business-level duplicates:", business_duplicates)

print(
    "Flagged outliers:",
    new_df["Is_Potential_Outlier"].sum()
)

# Stop if unexpected data quality issues are found
if any([
    new_df.isnull().sum().sum() > 0,
    new_df.duplicated().sum() > 0,
    invalid_prices > 0,
    invalid_relationships > 0,
    business_duplicates > 0
]):
    raise ValueError(
        "Data validation failed. Please investigate the data."
    )



# Step 6: Export cleaned and excluded datasets

# Create output folder if it does not exist
CLEANED_DIR.mkdir(parents=True, exist_ok=True)

# Export cleaned dataset
new_df.to_csv(
    CLEANED_FILE,
    index=False
)

# Export excluded records with their original row indexes
excluded_records.to_csv(
    EXCLUDED_FILE,
    index=True,
    index_label="Original_Row_Index"
)

print("\n---------- EXPORT SUMMARY ----------")

print("Original records:", original_rows)

print("Excluded records:", len(excluded_records))

print("Cleaned records:", len(new_df))

print("Flagged outliers:", new_df["Is_Potential_Outlier"].sum())

print("\nCleaned file:", CLEANED_FILE)

print("Excluded file:", EXCLUDED_FILE)

print("\nDatasets exported successfully!")