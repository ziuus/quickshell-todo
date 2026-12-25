#!/usr/bin/env python3
import sys
import os
import json
import re
import datetime
import subprocess
import urllib.request
import urllib.error
import urllib.parse
import argparse
import tempfile

STATE_DIR = os.environ.get("XDG_STATE_HOME") or os.path.expanduser("~/.local/state")
def profile_file(name, override):
    """Resolve user-owned input without silently migrating existing data."""
    explicit = os.environ.get(override)
    if explicit:
        return explicit
    current = os.path.join(STATE_DIR, name)
    legacy = os.path.expanduser(os.path.join("~/.local/state", name))
    # Existing pre-XDG widget data stays at its existing location until the user
    # deliberately moves it. A canonical file wins when both exist.
    if current != legacy and not os.path.lexists(current) and os.path.isfile(legacy) and os.path.getsize(legacy) > 0:
        return legacy
    return current

CONFIG_FILE = profile_file("calendar_config.json", "CALENDAR_CONFIG_FILE")
LOCAL_EVENTS_FILE = profile_file("calendar_local.json", "CALENDAR_LOCAL_FILE")
OUTPUT_FILE = os.environ.get("CALENDAR_OUTPUT_FILE") or os.path.join(STATE_DIR, "calendar_events.json")
TOKEN_FILE = os.environ.get("CALENDAR_GOOGLE_TOKEN_FILE") or os.path.join(STATE_DIR, "calendar_google_token.json")

def parse_ics_date(val):
    if not val:
        return None
    val = val.strip().replace("Z", "")
    try:
        if "T" in val:
            return datetime.datetime.strptime(val[:15], "%Y%m%dT%H%M%S")
        else:
            return datetime.datetime.strptime(val[:8], "%Y%m%d")
    except Exception:
        return None

def fetch_ics_events(url):
    events = []
    try:
        req = urllib.request.Request(url, headers={'User-Agent': 'QuickshellTodo/1.0'})
        with urllib.request.urlopen(req, timeout=5) as resp:
            content = resp.read().decode('utf-8', errors='ignore')

        now = datetime.datetime.now()
        horizon = now + datetime.timedelta(days=14)

        raw_events = content.split("BEGIN:VEVENT")
        for block in raw_events[1:]:
            end_pos = block.find("END:VEVENT")
            if end_pos != -1:
                block = block[:end_pos]

            summary = ""
            start_dt = None
            end_dt = None
            location = ""
            reminders = []

            for line in block.splitlines():
                line = line.strip()
                if line.startswith("SUMMARY:"):
                    summary = line[8:].replace("\\,", ",").replace("\\n", " ")
                elif line.startswith("DTSTART"):
                    parts = line.split(":", 1)
                    if len(parts) == 2:
                        start_dt = parse_ics_date(parts[1])
                elif line.startswith("DTEND"):
                    parts = line.split(":", 1)
                    if len(parts) == 2:
                        end_dt = parse_ics_date(parts[1])
                elif line.startswith("LOCATION:"):
                    location = line[9:].replace("\\,", ",")
                elif "TRIGGER:-PT" in line:
                    m = re.search(r"TRIGGER:-PT(\d+)([MH])", line)
                    if m:
                        val = int(m.group(1))
                        unit = m.group(2)
                        mins = val * 60 if unit == "H" else val
                        reminders.append({"method": "popup", "minutes": mins})

            if summary and start_dt:
                if start_dt.date() >= (now.date() - datetime.timedelta(days=1)) and start_dt.date() <= horizon.date():
                    time_str = start_dt.strftime("%I:%M %p").lstrip("0") if "T" in block else "All Day"
                    events.append({
                        "id": f"ics_{abs(hash(summary + start_dt.isoformat())) % 10000000}",
                        "title": summary,
                        "date": start_dt.strftime("%Y-%m-%d"),
                        "dateDisplay": start_dt.strftime("%a, %b %d"),
                        "time": time_str,
                        "location": location,
                        "reminders": reminders,
                        "isToday": (start_dt.date() == now.date()),
                        "sortKey": start_dt.isoformat(),
                        "source": "ics"
                    })
    except Exception as e:
        sys.stderr.write(f"Error fetching ICS: {e}\n")
    return events

def fetch_khal_events():
    events = []
    try:
        out = subprocess.check_output(
            ["khal", "list", "--format", "{start-date}|{start-time}|{title}|{location}", "today", "14d"],
            stderr=subprocess.DEVNULL,
            text=True
        )
        now = datetime.datetime.now()
        for line in out.splitlines():
            parts = line.strip().split("|")
            if len(parts) >= 3:
                d_str, t_str, title = parts[0], parts[1], parts[2]
                loc = parts[3] if len(parts) > 3 else ""
                try:
                    dt = datetime.datetime.strptime(d_str, "%d/%m/%Y")
                    iso_date = dt.strftime("%Y-%m-%d")
                    events.append({
                        "id": f"khal_{abs(hash(title + iso_date + t_str)) % 10000000}",
                        "title": title,
                        "date": iso_date,
                        "dateDisplay": dt.strftime("%a, %b %d"),
                        "time": t_str if t_str else "All Day",
                        "location": loc,
                        "reminders": [],
                        "isToday": (dt.date() == now.date()),
                        "sortKey": f"{iso_date}T{t_str}",
                        "source": "khal"
                    })
                except Exception:
                    pass
    except Exception:
        pass
    return events

def fetch_local_events(local_file=LOCAL_EVENTS_FILE):
    events = []
    if local_file and os.path.exists(local_file):
        try:
            with open(local_file, "r", encoding="utf-8") as f:
                data = json.load(f)
                now = datetime.datetime.now()
                for item in data:
                    try:
                        dt = datetime.datetime.strptime(item.get("date", ""), "%Y-%m-%d")
                        events.append({
                            "id": item.get("id"),
                            "title": item.get("title", "Event"),
                            "date": item.get("date", ""),
                            "dateDisplay": dt.strftime("%a, %b %d"),
                            "time": item.get("time", "All Day"),
                            "location": item.get("location", ""),
                            "reminders": item.get("reminders", []),
                            "isToday": (dt.date() == now.date()),
                            "sortKey": f"{item.get('date')}T{item.get('time')}",
                            "source": "local"
                        })
                    except Exception:
                        pass
        except Exception:
            pass
    return events

# --- Google Calendar API v3 Integration ---

def load_google_token(token_file=TOKEN_FILE):
    if not token_file or not os.path.exists(token_file):
        return None
    try:
        with open(token_file, "r", encoding="utf-8") as f:
            return json.load(f)
    except Exception as e:
        sys.stderr.write(f"Error reading token file {token_file}: {e}\n")
        return None

def is_token_expired(token_data):
    if not token_data or not isinstance(token_data, dict):
        return True
    access_token = token_data.get("access_token") or token_data.get("token")
    if not access_token:
        return True
    expiry_val = token_data.get("expiry") or token_data.get("expires_at")
    if not expiry_val:
        return False
    try:
        if isinstance(expiry_val, (int, float)):
            expiry_dt = datetime.datetime.fromtimestamp(expiry_val, tz=datetime.timezone.utc)
        elif isinstance(expiry_val, str):
            clean_exp = expiry_val.replace("Z", "+00:00")
            expiry_dt = datetime.datetime.fromisoformat(clean_exp)
            if expiry_dt.tzinfo is None:
                expiry_dt = expiry_dt.replace(tzinfo=datetime.timezone.utc)
        else:
            return True
        now_utc = datetime.datetime.now(datetime.timezone.utc)
        return expiry_dt <= (now_utc + datetime.timedelta(seconds=60))
    except Exception:
        return True

def refresh_google_token(token_data, token_file=TOKEN_FILE):
    if not token_data or not isinstance(token_data, dict):
        return None
    refresh_token = token_data.get("refresh_token")
    if not refresh_token:
        sys.stderr.write("No refresh_token found in token data\n")
        return None

    client_id = token_data.get("client_id", "")
    client_secret = token_data.get("client_secret", "")
    token_uri = token_data.get("token_uri", "https://oauth2.googleapis.com/token")

    payload = {
        "grant_type": "refresh_token",
        "refresh_token": refresh_token,
    }
    if client_id:
        payload["client_id"] = client_id
    if client_secret:
        payload["client_secret"] = client_secret

    try:
        data = urllib.parse.urlencode(payload).encode("utf-8")
        req = urllib.request.Request(
            token_uri,
            data=data,
            headers={"Content-Type": "application/x-www-form-urlencoded", "User-Agent": "QuickshellTodo/1.0"}
        )
        with urllib.request.urlopen(req, timeout=10) as resp:
            resp_data = json.loads(resp.read().decode("utf-8"))

        new_access_token = resp_data.get("access_token")
        if not new_access_token:
            sys.stderr.write("Refresh response missing access_token\n")
            return None

        token_data["access_token"] = new_access_token
        token_data["token"] = new_access_token
        if "refresh_token" in resp_data:
            token_data["refresh_token"] = resp_data["refresh_token"]
        if "expires_in" in resp_data:
            new_expiry = datetime.datetime.now(datetime.timezone.utc) + datetime.timedelta(seconds=int(resp_data["expires_in"]))
            token_data["expiry"] = new_expiry.isoformat()

        if token_file:
            os.makedirs(os.path.dirname(os.path.abspath(token_file)), exist_ok=True)
            with open(token_file, "w", encoding="utf-8") as f:
                json.dump(token_data, f, indent=2)

        return new_access_token
    except Exception as e:
        sys.stderr.write(f"Error refreshing Google token: {e}\n")
        return None

def get_valid_access_token(token_file=TOKEN_FILE):
    token_data = load_google_token(token_file)
    if not token_data:
        return None
    if is_token_expired(token_data):
        return refresh_google_token(token_data, token_file)
    return token_data.get("access_token") or token_data.get("token")

def parse_google_api_events(data):
    events = []
    items = data.get("items", []) if isinstance(data, dict) else []
    today_date = datetime.date.today()

    for item in items:
        if not isinstance(item, dict):
            continue
        if item.get("status") == "cancelled":
            continue

        summary = item.get("summary", "(No title)")
        location = item.get("location", "")
        event_id = item.get("id", "")

        start = item.get("start", {})
        start_dt = None
        is_all_day = False

        if "dateTime" in start and start["dateTime"]:
            try:
                dt_str = start["dateTime"].replace("Z", "+00:00")
                parsed_dt = datetime.datetime.fromisoformat(dt_str)
                if parsed_dt.tzinfo is not None:
                    start_dt = parsed_dt.astimezone()
                else:
                    start_dt = parsed_dt
            except Exception:
                start_dt = None
        elif "date" in start and start["date"]:
            try:
                start_dt = datetime.datetime.strptime(start["date"][:10], "%Y-%m-%d")
                is_all_day = True
            except Exception:
                start_dt = None

        if not start_dt:
            continue

        event_date = start_dt.date()
        date_str = event_date.strftime("%Y-%m-%d")
        date_display = start_dt.strftime("%a, %b %d")
        time_str = "All Day" if is_all_day else start_dt.strftime("%I:%M %p").lstrip("0")
        is_today = (event_date == today_date)
        sort_key = start_dt.isoformat()

        reminders = []
        rem_info = item.get("reminders", {})
        if rem_info.get("useDefault"):
            reminders.append({"method": "popup", "minutes": 10})
        for ov in rem_info.get("overrides", []):
            if isinstance(ov, dict):
                reminders.append({
                    "method": ov.get("method", "popup"),
                    "minutes": int(ov.get("minutes", 0))
                })

        events.append({
            "id": event_id,
            "title": summary,
            "date": date_str,
            "dateDisplay": date_display,
            "time": time_str,
            "location": location,
            "reminders": reminders,
            "isToday": is_today,
            "sortKey": sort_key,
            "source": "google"
        })

    return events

def fetch_google_events(token_file=TOKEN_FILE, calendar_id="primary", days=14):
    access_token = get_valid_access_token(token_file)
    if not access_token:
        return []

    now = datetime.datetime.now(datetime.timezone.utc)
    time_min = (now - datetime.timedelta(days=1)).strftime("%Y-%m-%dT00:00:00Z")
    time_max = (now + datetime.timedelta(days=days)).strftime("%Y-%m-%dT23:59:59Z")

    params = urllib.parse.urlencode({
        "timeMin": time_min,
        "timeMax": time_max,
        "singleEvents": "true",
        "orderBy": "startTime"
    })
    url = f"https://www.googleapis.com/calendar/v3/calendars/{urllib.parse.quote(calendar_id)}/events?{params}"

    headers = {
        "Authorization": f"Bearer {access_token}",
        "Accept": "application/json",
        "User-Agent": "QuickshellTodo/1.0"
    }

    req = urllib.request.Request(url, headers=headers)
    data = None
    try:
        try:
            with urllib.request.urlopen(req, timeout=10) as resp:
                data = json.loads(resp.read().decode("utf-8"))
        except urllib.error.HTTPError as e:
            if e.code == 401:
                # Token might have expired at Google; refresh and retry once
                token_data = load_google_token(token_file)
                if token_data:
                    new_token = refresh_google_token(token_data, token_file)
                    if new_token:
                        req.headers["Authorization"] = f"Bearer {new_token}"
                        with urllib.request.urlopen(req, timeout=10) as resp:
                            data = json.loads(resp.read().decode("utf-8"))
                    else:
                        return []
                else:
                    return []
            else:
                sys.stderr.write(f"Google Calendar API HTTP error {e.code}: {e.reason}\n")
                return []
    except Exception as e:
        sys.stderr.write(f"Error fetching Google Calendar events: {e}\n")
        return []

    if data is None:
        return []
    return parse_google_api_events(data)

def read_state_json(path, expected_type):
    """Missing/empty state means new profile; malformed nonempty state is an error."""
    try:
        with open(path, "r", encoding="utf-8") as f:
            raw = f.read()
    except FileNotFoundError:
        return expected_type()
    if not raw.strip():
        return expected_type()
    data = json.loads(raw)
    if not isinstance(data, expected_type):
        raise ValueError("unexpected JSON state type")
    return data


def write_state_json(path, data):
    # Atomic replacement prevents a failed write from truncating valid JSON.
    # Refuse a symlink rather than silently replacing a user's link.
    if os.path.islink(path):
        raise ValueError("refusing to replace a symlink")
    parent = os.path.dirname(os.path.abspath(path))
    os.makedirs(parent, exist_ok=True)
    temp_path = None
    try:
        with tempfile.NamedTemporaryFile("w", encoding="utf-8", dir=parent, delete=False) as f:
            temp_path = f.name
            json.dump(data, f, indent=2)
            f.write("\n")
            f.flush()
            os.fsync(f.fileno())
        os.replace(temp_path, path)
    finally:
        if temp_path and os.path.exists(temp_path):
            os.unlink(temp_path)


def handle_local_command(args, local_file, config_file, output_file):
    """Widget mutation/read commands never contact remote calendars."""
    if args.add_local is not None or args.add_local_json is not None:
        fields = args.add_local if args.add_local is not None else json.loads(args.add_local_json)
        if not isinstance(fields, list) or len(fields) != 3 or not all(isinstance(field, str) for field in fields):
            raise ValueError("expected title, date and time strings")
        title, date, time = fields
        rows = read_state_json(local_file, list)
        if any(not isinstance(row, dict) for row in rows):
            raise ValueError("unexpected local calendar row")
        # Preserve the existing integer-ID format used by QML.
        event_id = int(datetime.datetime.now().timestamp())
        existing = {row.get("id") for row in rows if isinstance(row, dict)}
        while event_id in existing:
            event_id += 1
        rows.append({"id": event_id, "title": title, "date": date or datetime.datetime.now().strftime("%Y-%m-%d"), "time": time or "All Day"})
        write_state_json(local_file, rows)
    elif args.delete_local is not None:
        rows = read_state_json(local_file, list)
        if any(not isinstance(row, dict) for row in rows):
            raise ValueError("unexpected local calendar row")
        write_state_json(local_file, [row for row in rows if row.get("id") != args.delete_local])
    elif args.read_ics_url:
        print(read_state_json(config_file, dict).get("ics_url", "").strip())
    elif args.save_ics_url is not None:
        config = read_state_json(config_file, dict)
        config["ics_url"] = args.save_ics_url.strip()
        write_state_json(config_file, config)
    elif args.read_output:
        print(json.dumps(read_state_json(output_file, list)))
    else:
        return None
    return 0


def main(argv=None):
    parser = argparse.ArgumentParser(description="Calendar sync helper for quickshell-todo")
    parser.add_argument("--fetch-google", action="store_true", help="Fetch only Google Calendar API v3 events")
    parser.add_argument("--fetch-ics", action="store_true", help="Fetch only ICS events")
    parser.add_argument("--fetch-khal", action="store_true", help="Fetch only khal events")
    parser.add_argument("--fetch-local", action="store_true", help="Fetch only local events")
    parser.add_argument("--token-file", default=None, help="Path to Google OAuth2 token file")
    parser.add_argument("--config", default=None, help="Path to calendar config file")
    parser.add_argument("--local-file", default=None, help="Path to local events file")
    parser.add_argument("--output", default=None, help="Path to output calendar_events.json file")
    widget = parser.add_mutually_exclusive_group()
    widget.add_argument("--add-local", nargs=3, metavar=("TITLE", "DATE", "TIME"))
    widget.add_argument("--add-local-json", metavar="JSON", help="Add local event from a JSON array of title, date and time")
    widget.add_argument("--delete-local", type=int, metavar="ID")
    widget.add_argument("--read-ics-url", action="store_true")
    widget.add_argument("--save-ics-url", metavar="URL")
    widget.add_argument("--read-output", action="store_true")

    args = parser.parse_args(argv)

    token_file = args.token_file or TOKEN_FILE
    config_file = args.config or CONFIG_FILE
    local_file = args.local_file or LOCAL_EVENTS_FILE
    output_file = args.output or OUTPUT_FILE

    try:
        result = handle_local_command(args, local_file, config_file, output_file)
        if result is not None:
            return result
    except (OSError, ValueError, TypeError, AttributeError) as e:
        sys.stderr.write(f"Local calendar state operation failed: {e}\n")
        return 1

    os.makedirs(os.path.dirname(os.path.abspath(output_file)), exist_ok=True)

    config = {}
    if os.path.exists(config_file):
        try:
            with open(config_file, "r", encoding="utf-8") as f:
                config = json.load(f)
        except Exception:
            config = {}

    all_events = []

    if args.fetch_google:
        calendar_id = config.get("google_calendar_id", "primary")
        all_events.extend(fetch_google_events(token_file=token_file, calendar_id=calendar_id))
    elif args.fetch_ics:
        ics_url = config.get("ics_url", "").strip()
        if ics_url:
            all_events.extend(fetch_ics_events(ics_url))
    elif args.fetch_khal:
        all_events.extend(fetch_khal_events())
    elif args.fetch_local:
        all_events.extend(fetch_local_events(local_file=local_file))
    else:
        # Unified fetch:
        # 1. Google Calendar API (if token file exists)
        if token_file and os.path.exists(token_file):
            calendar_id = config.get("google_calendar_id", "primary")
            all_events.extend(fetch_google_events(token_file=token_file, calendar_id=calendar_id))

        # 2. ICS URL (if configured)
        ics_url = config.get("ics_url", "").strip()
        if ics_url:
            all_events.extend(fetch_ics_events(ics_url))

        # 3. Khal events
        all_events.extend(fetch_khal_events())

        # 4. Local events
        all_events.extend(fetch_local_events(local_file=local_file))

    # Sort events by date/time
    all_events.sort(key=lambda x: x.get("sortKey", ""))

    try:
        with open(output_file, "w", encoding="utf-8") as f:
            json.dump(all_events, f, indent=2)
    except Exception as e:
        sys.stderr.write(f"Error writing output file {output_file}: {e}\n")

    print(json.dumps(all_events))
    return 0

if __name__ == "__main__":
    sys.exit(main())
