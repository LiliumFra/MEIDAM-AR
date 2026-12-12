"""Fixture check for a subset of POST /meidam/v1/cases 0.3.0; no I/O beyond local files."""
from copy import deepcopy
from datetime import date
import json
from pathlib import Path
import unittest
from urllib.parse import urlsplit

from jsonschema import Draft202012Validator

ROOT = Path(__file__).resolve().parents[1]
MATRIX = json.loads((ROOT / "tests/fixtures/publish-found-030.json").read_text(encoding="utf-8"))
SCHEMA = json.loads((ROOT / "dist/standard/0.3.0/pet.schema.json").read_text(encoding="utf-8"))


def make_document(case):
    doc = deepcopy(MATRIX["base"])
    for path, value in case["set"].items():
        container = doc
        *parents, key = path.split(".")
        for parent in parents:
            container = container[parent]
        container[key] = value
    for path in case["remove"]:
        container = doc
        *parents, key = path.split(".")
        for parent in parents:
            container = container[parent]
        del container[key]
    return doc


def publication_errors(doc, today):
    """Check documented cross-field rules after schema validation, never resolve URLs."""
    result = []
    pet, found = doc.get("pet"), doc.get("found_pet")
    if not isinstance(found, dict):
        result.append("found-case-required")
    if not isinstance(pet, dict):
        result.append("pet-required")
    if result:
        return result

    photos = pet.get("photos")
    if not isinstance(photos, list) or not 1 <= len(photos) <= 6:
        result.append("photo-count")

    origin = found["origin"]
    endpoint = urlsplit(origin["url"])
    if endpoint.scheme != "https":
        result.append("origin-scheme")
    if endpoint.hostname != origin["publisher"].lower():
        result.append("origin-host")
    if "/" in origin["id"]:
        result.append("id-slash")

    age = (today - date.fromisoformat(found["found_at"])).days
    if age < 0:
        result.append("found-at-future")
    if age > 60:
        result.append("found-at-too-old")

    loc = found["location"]
    coordinates = loc.get("lat") is not None and loc.get("lng") is not None
    locality = bool(loc["state"] and (loc.get("city") or "").strip())
    if not (coordinates or locality):
        result.append("location-incomplete")
    return result


class FoundPublicationMatrix(unittest.TestCase):
    def test_structure_and_publication_are_independent(self):
        Draft202012Validator.check_schema(SCHEMA)
        validator = Draft202012Validator(SCHEMA, format_checker=Draft202012Validator.FORMAT_CHECKER)
        today = date.fromisoformat(MATRIX["today_utc"])
        for case in MATRIX["cases"]:
            with self.subTest(case=case["id"]):
                doc = make_document(case)
                self.assertEqual(validator.is_valid(doc), case["schema_valid"])
                if case["schema_valid"]:
                    self.assertEqual(publication_errors(doc, today), case["profile_errors"])


if __name__ == "__main__":
    unittest.main()
