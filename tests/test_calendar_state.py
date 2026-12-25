"""Isolated regression of actual calendar helper CLI and QML wiring."""
import json
import os
import pathlib
import re
import subprocess
import sys
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
HELPER = ROOT / "calendar_sync.py"

class CalendarStateTests(unittest.TestCase):
    def setUp(self):
        self.sandbox = tempfile.TemporaryDirectory()
        self.addCleanup(self.sandbox.cleanup)
        root = pathlib.Path(self.sandbox.name)
        self.home = root / "fake home"
        self.legacy = self.home / ".local/state"
        self.xdg = root / "custom state"
        self.legacy.mkdir(parents=True)
        self.xdg.mkdir()
        self.env = {key: val for key, val in os.environ.items()
                    if not key.startswith("CALENDAR_") and key not in ("XDG_STATE_HOME", "HOME")}
        self.env.update(HOME=str(self.home), XDG_STATE_HOME=str(self.xdg))
    def cli(self, *args, ok=True):
        result = subprocess.run([sys.executable, str(HELPER), *args], env=self.env,
                                capture_output=True, text=True, check=False)
        self.assertEqual(result.returncode == 0, ok, result.stderr)
        return result.stdout
    def read(self, path):
        return json.loads(path.read_text())
    def add(self, title="Fixture"):
        self.cli("--add-local", title, "2026-12-26", "10:00 AM")
    def test_fresh_custom_state_round_trip(self):
        self.add()
        self.assertFalse((self.legacy/"calendar_local.json").exists())
        rows = self.read(self.xdg/"calendar_local.json")
        self.assertEqual(rows[0]["title"],"Fixture")
        output = json.loads(self.cli("--fetch-local"))
        self.assertEqual(output[0]["id"],rows[0]["id"])
        self.assertEqual(json.loads(self.cli("--read-output")),output)
        self.cli("--delete-local",str(rows[0]["id"]))
        self.assertEqual(json.loads(self.cli("--fetch-local")),[])
    def test_empty_local_json_default_home(self):
        self.env.pop("XDG_STATE_HOME")
        path = self.legacy/"calendar_local.json"
        path.touch()
        self.add()
        self.assertEqual(self.read(path)[0]["title"],"Fixture")
    def test_empty_legacy_does_not_override_new_xdg(self):
        path = self.legacy/"calendar_local.json"
        path.touch()
        self.add()
        self.assertEqual(path.read_text(),"")
        self.assertEqual(self.read(self.xdg/"calendar_local.json")[0]["title"],"Fixture")
    def test_nonempty_legacy_is_used_in_place_without_migration(self):
        path = self.legacy/"calendar_local.json"
        path.write_text('[{"id":7,"title":"Existing","date":"2026-12-25","time":"All Day"}]')
        self.add()
        self.assertEqual([row["title"] for row in self.read(path)],["Existing","Fixture"])
        self.assertFalse((self.xdg/"calendar_local.json").exists())
        self.assertEqual(len(json.loads(self.cli("--fetch-local"))),2)
    def test_existing_xdg_wins_without_touching_legacy(self):
        legacy = self.legacy/"calendar_local.json"
        legacy.write_text('[{"id":8,"title":"Old"}]')
        canonical = self.xdg/"calendar_local.json"
        canonical.write_text("[]")
        before = legacy.read_bytes()
        self.add()
        self.assertEqual(legacy.read_bytes(),before)
        self.assertEqual(self.read(canonical)[0]["title"],"Fixture")
    def test_explicit_local_config_output_overrides(self):
        self.env.update(CALENDAR_LOCAL_FILE=str(self.home/"local.json"),
                        CALENDAR_CONFIG_FILE=str(self.home/"config.json"),
                        CALENDAR_OUTPUT_FILE=str(self.home/"output.json"))
        self.add()
        self.cli("--save-ics-url","https://example.invalid/calendar")
        self.assertEqual(self.cli("--read-ics-url").strip(),"https://example.invalid/calendar")
        self.cli("--fetch-local")
        self.assertTrue((self.home/"output.json").is_file())
        self.assertEqual(json.loads(self.cli("--read-output"))[0]["title"],"Fixture")
        self.assertFalse((self.xdg/"calendar_local.json").exists())
    def test_saving_url_preserves_other_config_values(self):
        path = self.xdg/"calendar_config.json"
        path.write_text('{"google_calendar_id":"fixture","other":true}')
        self.cli("--save-ics-url","  https://example.invalid/fixture  ")
        self.assertEqual(self.cli("--read-ics-url").strip(),"https://example.invalid/fixture")
        self.assertEqual(self.read(path),{"google_calendar_id":"fixture","other":True,"ics_url":"https://example.invalid/fixture"})
    def test_malformed_data_does_not_get_overwritten(self):
        path=self.xdg/"calendar_local.json"
        for content in ["not-json",'{"unexpected":1}',"[3]"]:
            path.write_text(content)
            self.cli("--add-local","Fixture","2026-12-26","",ok=False)
            self.assertEqual(path.read_text(),content)
        config=self.xdg/"calendar_config.json"
        config.write_text("bad-json")
        self.cli("--save-ics-url","https://example.invalid",ok=False)
        self.assertEqual(config.read_text(),"bad-json")
    def test_json_event_title_preserves_literal_option_end(self):
        self.cli("--add-local-json", json.dumps(["--", "2026-12-26", "All Day"]))
        self.assertEqual(self.read(self.xdg/"calendar_local.json")[0]["title"], "--")
        self.assertEqual(json.loads(self.cli("--fetch-local"))[0]["title"], "--")

    def test_invalid_json_event_payload_preserves_state(self):
        self.add("Existing")
        path = self.xdg/"calendar_local.json"
        before = path.read_bytes()
        for payload in ["not-json", '{}', '["one"]', '["title", 123, "time"]']:
            self.cli("--add-local-json", payload, ok=False)
            self.assertEqual(path.read_bytes(), before)

    def test_qml_all_calendar_operations_route_through_same_helper(self):
        qml=(ROOT/"TodoWidget.qml").read_text()
        for command in ["--add-local-json","--delete-local","--read-ics-url","--save-ics-url","--read-output"]:
            self.assertIn('root.calendarCommand(["'+command+'"',qml)
        self.assertIn("root.calendarCommand([])",qml)
        self.assertNotRegex(qml,r"calendar_(local|config|events)\.json")
        self.assertNotIn("touch ~/.local/state/calendar_local.json",(ROOT/"install.sh").read_text())
        script=re.search(r"'(helper=\"\$1\"; shift;.*?exit 1)'",qml).group(1)
        # Actual shell command from QML, including helper path containing spaces.
        sibling=self.home/"space dir"
        sibling.mkdir()
        copied=sibling/"calendar_sync.py"
        copied.write_bytes(HELPER.read_bytes())
        result=subprocess.run(["bash","-c",script,"bash",str(copied),"--add-local-json",json.dumps(["Quote ' fixture","2026-12-26","All Day"])],env=self.env,capture_output=True,text=True)
        self.assertEqual(result.returncode,0,result.stderr)
        self.assertEqual(self.read(self.xdg/"calendar_local.json")[0]["title"],"Quote ' fixture")

if __name__ == "__main__":
    unittest.main()
