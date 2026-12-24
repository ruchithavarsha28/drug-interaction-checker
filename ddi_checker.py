
from pathlib import Path
import glob
import pandas as pd


# Find all DDInter CSV files beside this Python file.
DATA_FOLDER = Path(__file__).resolve().parent
CSV_PATTERN = str(DATA_FOLDER / "ddinter_downloads_code_*.csv")

# Store the severity levels recorded by DDInter.
INTERACTIONS = {}

# Map common drug names to the names used in the dataset.
DRUG_ALIASES = {
    "aspirin": "acetylsalicylic acid",
}


def normalize_drug_name(name):
    """Normalize drug names and handle known aliases."""
    normalized = str(name).strip().casefold()
    return DRUG_ALIASES.get(normalized, normalized)


def load_ddinter_data():
    """Load interaction records from all available DDInter CSV files."""
    files = sorted(glob.glob(CSV_PATTERN))

    if not files:
        raise FileNotFoundError(
            "No DDInter CSV files found in the project folder."
        )

    for file_path in files:
        df = pd.read_csv(
            file_path, dtype=str, keep_default_na=False
        )

        required_columns = {"Drug_A", "Drug_B", "Level"}

        if not required_columns.issubset(df.columns):
            raise ValueError(
                f"Unexpected columns in {Path(file_path).name}"
            )

        for _, row in df.iterrows():
            drug_a = normalize_drug_name(row["Drug_A"])
            drug_b = normalize_drug_name(row["Drug_B"])
            level = row["Level"].strip().title() or "Unknown"

            if not drug_a or not drug_b:
                continue

            pair = tuple(sorted((drug_a, drug_b)))
            INTERACTIONS.setdefault(pair, set()).add(level)

    print(f"DDInter files loaded: {len(files)}")
    print(f"Unique drug pairs loaded: {len(INTERACTIONS)}")


def check_drug_pair(drug1, drug2):
    """Look up a drug pair in the DDInter dataset."""
    name1 = normalize_drug_name(drug1)
    name2 = normalize_drug_name(drug2)
    pair = tuple(sorted((name1, name2)))

    levels = INTERACTIONS.get(pair)

    if not levels:
        return {
            "severity": "Not found in DDInter dataset",
            "description": (
                "No matching interaction record was found in the "
                "loaded DDInter data. This does not mean the "
                "combination is safe."
            )
        }

    if len(levels) > 1:
        return {
            "severity": "Conflicting records",
            "description": (
                "DDInter contains multiple severity levels for "
                f"this pair: {', '.join(sorted(levels))}. "
                "The records need further review."
            )
        }

    severity = next(iter(levels))

    return {
        "severity": severity,
        "description": (
            f"DDInter lists this interaction with severity level "
            f"'{severity}'. The downloaded CSV files do not "
            "provide a detailed clinical explanation."
        )
    }


# Load the dataset when this module is imported.
load_ddinter_data()
