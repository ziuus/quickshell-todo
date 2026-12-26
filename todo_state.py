#!/usr/bin/env python3
"""Read/save only the widget's local todo state; no network or calendar access."""
import argparse
import json
import os
from pathlib import Path
import sys
import tempfile


def state_path():
    legacy = Path.home() / ".local/state/todos.json"
    state = os.environ.get("XDG_STATE_HOME")
    canonical = Path(state) / "todos.json" if state else legacy
    if canonical != legacy and not canonical.exists() and not canonical.is_symlink():
        if legacy.is_symlink():
            return legacy
        if legacy.exists() and legacy.read_text(encoding="utf-8").strip():
            return legacy
    return canonical


def validate_tasks(tasks):
    if not isinstance(tasks, list):
        raise ValueError("invalid task list")
    for item in tasks:
        if isinstance(item, str) and item.strip():
            continue
        if not isinstance(item, dict) or not isinstance(item.get("text"), str) or not item["text"].strip():
            raise ValueError("invalid task entry")
        if "done" in item and not isinstance(item["done"], bool):
            raise ValueError("invalid task completion")
        if "type" in item and item["type"] not in ("today", "daily"):
            raise ValueError("invalid task type")
        if "lastCompletedDate" in item and not isinstance(item["lastCompletedDate"], str):
            raise ValueError("invalid task completion date")


def validate_existing(data):
    if isinstance(data, list):
        validate_tasks(data)
        return
    if not isinstance(data, dict):
        raise ValueError("invalid todo state")
    if "lastResetDate" in data and not isinstance(data["lastResetDate"], str):
        raise ValueError("invalid reset date")
    for key in ("tasks", "master"):
        if key in data:
            validate_tasks(data[key])
            return
    if "today" in data or "daily" in data:
        validate_tasks(data.get("today", []))
        validate_tasks(data.get("daily", []))
        return
    raise ValueError("unrecognized todo state")


def read_state(path):
    if path.is_symlink():
        raise ValueError("refusing symlink todo state")
    try:
        raw = path.read_text(encoding="utf-8")
    except FileNotFoundError:
        return []
    if not raw.strip():
        return []
    data = json.loads(raw)
    validate_existing(data)
    return data


def save_state(path, payload):
    data = json.loads(payload)
    if not isinstance(data, dict) or not isinstance(data.get("lastResetDate"), str) or "tasks" not in data:
        raise ValueError("invalid save payload")
    validate_tasks(data["tasks"])
    # A corrupted existing file is never treated as an empty task list.
    read_state(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    fd, temporary = tempfile.mkstemp(prefix=".todos-", suffix=".tmp", dir=path.parent)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as stream:
            json.dump(data, stream, ensure_ascii=False, indent=2)
            stream.write("\n")
            stream.flush()
            os.fsync(stream.fileno())
        os.replace(temporary, path)
    finally:
        if os.path.exists(temporary):
            os.unlink(temporary)


def main():
    parser = argparse.ArgumentParser()
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--read", action="store_true")
    mode.add_argument("--save-json")
    args = parser.parse_args()
    try:
        path = state_path()
        if args.read:
            print(json.dumps(read_state(path), ensure_ascii=False))
        else:
            save_state(path, args.save_json)
    except (OSError, ValueError) as exc:
        print(f"Todo state was not saved/read: {exc}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
