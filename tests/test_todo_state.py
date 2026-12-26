import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]


class TodoStateTest(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="todo-state-test-")
        self.addCleanup(self.temp.cleanup)
        self.home = Path(self.temp.name) / "home with spaces"
        self.home.mkdir()
        self.state = Path(self.temp.name) / "xdg state"
        self.env = {"HOME": str(self.home), "XDG_STATE_HOME": str(self.state), "PATH": os.environ["PATH"]}
        self.file = self.state / "todos.json"
        self.payload = {"lastResetDate": "2026-12-26", "tasks": [{"text": 'quotes " newline\n -- ☃', "done": False, "type": "daily", "lastCompletedDate": ""}]}

    def cli(self, *args, helper=None):
        return subprocess.run([sys.executable, str(helper or ROOT / "todo_state.py"), *args], env=self.env, text=True, capture_output=True, timeout=5)

    def test_fresh_state_and_restart(self):
        first = self.cli("--read")
        self.assertEqual(first.returncode, 0, first.stderr)
        self.assertEqual(json.loads(first.stdout), [])
        self.assertFalse(self.file.exists())
        self.assertEqual(self.cli("--save-json", json.dumps(self.payload)).returncode, 0)
        self.assertEqual(json.loads(self.cli("--read").stdout), self.payload)
        self.assertEqual(list(self.state.glob(".todos-*.tmp")), [])

    def test_corrupt_original_not_overwritten(self):
        self.state.mkdir()
        malformed = b"{broken original"
        self.file.write_bytes(malformed)
        self.assertNotEqual(self.cli("--read").returncode, 0)
        self.assertNotEqual(self.cli("--save-json", json.dumps(self.payload)).returncode, 0)
        self.assertEqual(self.file.read_bytes(), malformed)

    def test_invalid_payload_preserves_original(self):
        self.assertEqual(self.cli("--save-json", json.dumps(self.payload)).returncode, 0)
        before = self.file.read_bytes()
        self.assertNotEqual(self.cli("--save-json", '{"tasks": [null], "lastResetDate":"x"}').returncode, 0)
        self.assertEqual(self.file.read_bytes(), before)

    def test_legacy_used_without_moving_then_canonical_preferred(self):
        old = self.home / ".local/state/todos.json"
        old.parent.mkdir(parents=True)
        old.write_text('["legacy fixture"]')
        self.assertEqual(json.loads(self.cli("--read").stdout), ["legacy fixture"])
        self.assertEqual(self.cli("--save-json", json.dumps(self.payload)).returncode, 0)
        self.assertFalse(self.file.exists())
        self.assertEqual(json.loads(old.read_text()), self.payload)
        self.state.mkdir()
        self.file.write_text('[]')
        self.assertEqual(json.loads(self.cli("--read").stdout), [])

    def test_blank_legacy_does_not_override_custom_xdg(self):
        old = self.home / ".local/state/todos.json"
        old.parent.mkdir(parents=True)
        old.write_text("  \n")
        self.assertEqual(self.cli("--save-json", json.dumps(self.payload)).returncode, 0)
        self.assertEqual(json.loads(self.file.read_text()), self.payload)
        self.assertEqual(old.read_text(), "  \n")

    def test_symlink_state_is_not_replaced_or_followed(self):
        self.state.mkdir()
        target = self.home / "private-synthetic.json"
        target.write_text("[]")
        self.file.symlink_to(target)
        self.assertNotEqual(self.cli("--read").returncode, 0)
        self.assertNotEqual(self.cli("--save-json", json.dumps(self.payload)).returncode, 0)
        self.assertTrue(self.file.is_symlink())
        self.assertEqual(target.read_text(), "[]")

    def test_installer_copies_actual_task_helper_without_touching_state(self):
        result = subprocess.run(["bash", str(ROOT/"install.sh")], cwd=ROOT, env=self.env, text=True, capture_output=True, timeout=5)
        self.assertEqual(result.returncode, 0, result.stderr)
        helper = self.home / ".config/quickshell-todo-widget/todo_state.py"
        self.assertTrue(helper.is_file())
        self.assertFalse(self.file.exists())
        self.assertFalse((self.home/".local/state/todos.json").exists())
        self.assertEqual(self.cli("--save-json", json.dumps(self.payload), helper=helper).returncode, 0)
        self.assertEqual(json.loads(self.cli("--read", helper=helper).stdout), self.payload)


if __name__ == "__main__":
    unittest.main()
