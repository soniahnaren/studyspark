import json
from ..utils.config import CATALOG_PATH


def load_catalog():
    with open(CATALOG_PATH, "r", encoding="utf-8") as f:
        return json.load(f)
