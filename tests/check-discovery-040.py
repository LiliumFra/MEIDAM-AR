#!/usr/bin/env python3
"""Check the source schemas; does not perform network verification."""
import copy
import json
from pathlib import Path
import unittest

from jsonschema import Draft202012Validator, FormatChecker

ROOT = Path(__file__).resolve().parents[1]

def load_source(version):
    return json.loads((ROOT / "exchange" / f"{version}.json").read_text(encoding="utf-8"))

if not {"hostname", "date-time", "uri"}.issubset(FormatChecker.checkers):
    raise SystemExit("Install jsonschema[format] to test hostname, date-time and URI formats")

SOURCE = load_source("0.4.0")
PRIOR = load_source("0.3.0")

def validator(name):
    schema = SOURCE["schemas"][name]
    Draft202012Validator.check_schema(schema)
    return Draft202012Validator(schema, format_checker=FormatChecker())

class DiscoveryContract(unittest.TestCase):
    def test_data_fixtures(self):
        fixtures = json.loads((ROOT / "tests/fixtures/discovery-040.json").read_text(encoding="utf-8"))
        for fixture in fixtures:
            with self.subTest(case=fixture["id"]):
                document = copy.deepcopy(SOURCE[fixture["schema"].lower()]["example"])
                for key in fixture.get("remove", []):
                    document.pop(key, None)
                document.update(fixture.get("patch", {}))
                self.assertEqual(validator(fixture["schema"]).is_valid(document), fixture["valid"])

    def test_legacy_discovery_unchanged(self):
        old = copy.deepcopy(PRIOR["schemas"]["Discovery"])
        current = copy.deepcopy(SOURCE["schemas"]["Discovery"])
        current["properties"].pop("directory_url")
        self.assertEqual(current, old)
        self.assertTrue(validator("Discovery").is_valid(PRIOR["discovery"]["example"]))

if __name__ == "__main__":
    unittest.main()
