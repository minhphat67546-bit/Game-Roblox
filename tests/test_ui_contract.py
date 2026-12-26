import importlib.util
import json
import tempfile
import unittest
from pathlib import Path
from xml.etree.ElementTree import Element, SubElement, ElementTree

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location("ui_contract", ROOT / "scripts/check_ui_contract.py")
guard = importlib.util.module_from_spec(spec)
spec.loader.exec_module(guard)

class ContractTests(unittest.TestCase):
    def test_palette_matches_and_detects_drift(self):
        source = 'FlightHUD.theme={deep=hex("2D2852"),accent=hex("59E6F6"),}'
        expected = {"deep": "2D2852", "accent": "59E6F6"}
        self.assertEqual(guard.parse_palette(source), expected)
        guard.check_palette(expected, source)
        with self.assertRaisesRegex(ValueError, "palette"):
            guard.check_palette({"deep": "000000", "accent": "59E6F6"}, source)

    def test_palette_rejects_duplicate_or_unparsed_token(self):
        for block in ['deep=hex("2D2852"),deep=hex("000000")', 'deep=hex("GG0000")', 'deep=custom()']:
            with self.subTest(block=block), self.assertRaises(ValueError):
                guard.parse_palette("FlightHUD.theme={" + block + "}")

    def test_exact_packed_sources(self):
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "game.rbxlx"
            def write(scripts):
                root = Element("roblox")
                service = SubElement(root, "Item", {"class": "StarterPlayerScripts"})
                for name, source in scripts:
                    prop = SubElement(SubElement(service, "Item", {"class": "ModuleScript"}), "Properties")
                    SubElement(prop, "string", {"name":"Name"}).text = name
                    SubElement(prop, "ProtectedString", {"name":"Source"}).text = source
                ElementTree(root).write(path, encoding="utf-8")
            expected = {"FlightHUD": "return {}\n", "PackStyle": "return 1\n"}
            write(list(expected.items()))
            self.assertEqual(guard.check_place(path, expected), 2)
            for wrong in [[("FlightHUD", "old"), ("PackStyle", "return 1\n")],
                          [("FlightHUD", "return {}\n")],
                          list(expected.items()) + [("FlightHUD", "return {}\n")],
                          list(expected.items()) + [("Unexpected", "return 0")]]:
                write(wrong)
                with self.assertRaises(ValueError):
                    guard.check_place(path, expected)

if __name__ == "__main__":
    unittest.main()
