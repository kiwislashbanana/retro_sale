import json
from pathlib import Path
from pprint import pprint

from ml.product_analyzer import analyze_product


BASE_DIR = Path(__file__).resolve().parent
TEST_DATA_DIR = BASE_DIR / "test_data"


def main() -> None:
    for json_path in sorted(TEST_DATA_DIR.glob("*.json")):
        with json_path.open("r", encoding="utf-8") as file:
            product = json.load(file)

        print(f"\n=== {json_path.name} ===")
        pprint(analyze_product(product), sort_dicts=False)


if __name__ == "__main__":
    main()
