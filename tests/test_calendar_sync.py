import os
import sys
import json
import datetime
import urllib.error
from unittest.mock import patch, MagicMock
import pytest

# Ensure quickshell-todo root is in sys.path
sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), "..")))

import calendar_sync as cs

def is_recent_iso(iso_str):
    try:
        clean = iso_str.replace("Z", "+00:00")
        dt = datetime.datetime.fromisoformat(clean)
        diff = abs((datetime.datetime.now(datetime.timezone.utc) - dt).total_seconds())
        # Should be within 10 seconds of 1 hour from now (3600s)
        return abs(diff - 3600) < 60
    except Exception:
        return False

@pytest.fixture
def tmp_state(tmp_path):
    token_file = tmp_path / "calendar_google_token.json"
    config_file = tmp_path / "calendar_config.json"
    local_file = tmp_path / "calendar_local.json"
    output_file = tmp_path / "calendar_events.json"
    return {
        "dir": tmp_path,
        "token": str(token_file),
        "config": str(config_file),
        "local": str(local_file),
        "output": str(output_file)
    }

class TestTokenExpiryAndRefresh:
    def test_is_token_expired_future_iso(self):
        token_data = {
            "access_token": "valid_token",
            "expiry": (datetime.datetime.now(datetime.timezone.utc) + datetime.timedelta(hours=1)).isoformat()
        }
        assert cs.is_token_expired(token_data) is False

    def test_is_token_expired_past_iso(self):
        token_data = {
            "access_token": "expired_token",
            "expiry": (datetime.datetime.now(datetime.timezone.utc) - datetime.timedelta(hours=1)).isoformat()
        }
        assert cs.is_token_expired(token_data) is True

    def test_is_token_expired_near_future_within_60s(self):
        token_data = {
            "access_token": "expiring_soon_token",
            "expiry": (datetime.datetime.now(datetime.timezone.utc) + datetime.timedelta(seconds=30)).isoformat()
        }
        assert cs.is_token_expired(token_data) is True

    def test_is_token_expired_timestamp(self):
        future_ts = (datetime.datetime.now(datetime.timezone.utc) + datetime.timedelta(hours=2)).timestamp()
        token_data = {"access_token": "valid_token", "expiry": future_ts}
        assert cs.is_token_expired(token_data) is False

        past_ts = (datetime.datetime.now(datetime.timezone.utc) - datetime.timedelta(hours=2)).timestamp()
        token_data = {"access_token": "valid_token", "expiry": past_ts}
        assert cs.is_token_expired(token_data) is True

    def test_is_token_expired_missing_token_or_empty(self):
        assert cs.is_token_expired({}) is True
        assert cs.is_token_expired({"access_token": ""}) is True
        assert cs.is_token_expired(None) is True

    def test_refresh_google_token_success(self, tmp_state):
        token_path = tmp_state["token"]
        initial_token_data = {
            "access_token": "old_token",
            "refresh_token": "my_refresh_token",
            "token_uri": "https://oauth2.googleapis.com/token",
            "client_id": "client123",
            "client_secret": "secret123",
            "expiry": "2020-01-01T00:00:00Z"
        }
        with open(token_path, "w") as f:
            json.dump(initial_token_data, f)

        mock_resp_payload = {
            "access_token": "new_refreshed_access_token",
            "expires_in": 3600,
            "token_type": "Bearer"
        }
        mock_resp = MagicMock()
        mock_resp.read.return_value = json.dumps(mock_resp_payload).encode("utf-8")
        mock_resp.__enter__.return_value = mock_resp

        with patch("urllib.request.urlopen", return_value=mock_resp) as mock_urlopen:
            res = cs.refresh_google_token(initial_token_data, token_file=token_path)
            assert res == "new_refreshed_access_token"
            assert mock_urlopen.called

            # Check that token file was updated on disk
            with open(token_path, "r") as f:
                saved = json.load(f)
            assert saved["access_token"] == "new_refreshed_access_token"
            assert "expiry" in saved
            assert is_recent_iso(saved["expiry"])

    def test_refresh_google_token_no_refresh_token(self):
        token_data = {"access_token": "token_only"}
        assert cs.refresh_google_token(token_data, "some_path") is None

    def test_refresh_google_token_http_error(self, tmp_state):
        token_data = {
            "refresh_token": "bad_token",
            "token_uri": "https://oauth2.googleapis.com/token"
        }
        with patch("urllib.request.urlopen", side_effect=urllib.error.HTTPError("url", 400, "Bad Request", {}, None)):
            res = cs.refresh_google_token(token_data, tmp_state["token"])
            assert res is None


class TestGoogleCalendarEventsFetchAndParse:
    def test_fetch_google_events_missing_token_file(self):
        res = cs.fetch_google_events(token_file="/nonexistent/path/token.json")
        assert res == []

    def test_fetch_google_events_corrupt_token_file(self, tmp_state):
        with open(tmp_state["token"], "w") as f:
            f.write("{invalid_json: ...")
        res = cs.fetch_google_events(token_file=tmp_state["token"])
        assert res == []

    def test_fetch_google_events_success_and_schema(self, tmp_state):
        token_data = {
            "access_token": "valid_bearer_token",
            "expiry": (datetime.datetime.now(datetime.timezone.utc) + datetime.timedelta(hours=2)).isoformat()
        }
        with open(tmp_state["token"], "w") as f:
            json.dump(token_data, f)

        today_iso = datetime.date.today().isoformat()
        tomorrow_iso = (datetime.date.today() + datetime.timedelta(days=1)).isoformat()

        api_response_data = {
            "kind": "calendar#events",
            "items": [
                {
                    "id": "event_timed_today",
                    "status": "confirmed",
                    "summary": "Team Architecture Sync",
                    "location": "Virtual / Meet",
                    "start": {
                        "dateTime": f"{today_iso}T14:30:00Z"
                    },
                    "end": {
                        "dateTime": f"{today_iso}T15:30:00Z"
                    },
                    "reminders": {
                        "useDefault": False,
                        "overrides": [
                            {"method": "popup", "minutes": 15},
                            {"method": "email", "minutes": 60}
                        ]
                    }
                },
                {
                    "id": "event_all_day_tomorrow",
                    "status": "confirmed",
                    "summary": "Linux Foundation Conference",
                    "location": "Convention Center",
                    "start": {
                        "date": tomorrow_iso
                    },
                    "end": {
                        "date": tomorrow_iso
                    },
                    "reminders": {
                        "useDefault": True
                    }
                },
                {
                    "id": "event_cancelled",
                    "status": "cancelled",
                    "summary": "Cancelled Meeting",
                    "start": {
                        "dateTime": f"{today_iso}T18:00:00Z"
                    }
                },
                {
                    "id": "event_minimal_no_summary",
                    "status": "confirmed",
                    "start": {
                        "dateTime": f"{tomorrow_iso}T09:00:00+02:00"
                    }
                }
            ]
        }

        mock_resp = MagicMock()
        mock_resp.read.return_value = json.dumps(api_response_data).encode("utf-8")
        mock_resp.__enter__.return_value = mock_resp

        with patch("urllib.request.urlopen", return_value=mock_resp) as mock_call:
            events = cs.fetch_google_events(token_file=tmp_state["token"])
            assert len(events) == 3  # cancelled event must be skipped

            # Verify Timed Event
            e1 = next(e for e in events if e["id"] == "event_timed_today")
            assert e1["title"] == "Team Architecture Sync"
            assert e1["date"] == today_iso
            assert e1["location"] == "Virtual / Meet"
            assert e1["isToday"] is True
            assert e1["source"] == "google"
            assert "time" in e1 and e1["time"] != "All Day"
            assert e1["reminders"] == [
                {"method": "popup", "minutes": 15},
                {"method": "email", "minutes": 60}
            ]

            # Verify All Day Event
            e2 = next(e for e in events if e["id"] == "event_all_day_tomorrow")
            assert e2["title"] == "Linux Foundation Conference"
            assert e2["date"] == tomorrow_iso
            assert e2["time"] == "All Day"
            assert e2["isToday"] is False
            assert e2["source"] == "google"
            assert e2["reminders"] == [{"method": "popup", "minutes": 10}]

            # Verify Minimal Event
            e3 = next(e for e in events if e["id"] == "event_minimal_no_summary")
            assert e3["title"] == "(No title)"
            assert e3["location"] == ""
            assert e3["reminders"] == []

    def test_fetch_google_events_401_retry_flow(self, tmp_state):
        token_data = {
            "access_token": "expired_in_google_api",
            "refresh_token": "valid_refresh",
            "token_uri": "https://oauth2.googleapis.com/token",
            "expiry": (datetime.datetime.now(datetime.timezone.utc) + datetime.timedelta(hours=1)).isoformat()
        }
        with open(tmp_state["token"], "w") as f:
            json.dump(token_data, f)

        api_response_data = {
            "items": [
                {
                    "id": "event_ok",
                    "status": "confirmed",
                    "summary": "After Refresh",
                    "start": {"date": "2026-11-25"}
                }
            ]
        }

        # First call: 401 error.
        # Second call (refresh token endpoint): HTTP 200 with new token.
        # Third call (retry API with new token): HTTP 200 with events.
        refresh_resp = MagicMock()
        refresh_resp.read.return_value = json.dumps({"access_token": "fresh_token", "expires_in": 3600}).encode("utf-8")
        refresh_resp.__enter__.return_value = refresh_resp

        api_resp = MagicMock()
        api_resp.read.return_value = json.dumps(api_response_data).encode("utf-8")
        api_resp.__enter__.return_value = api_resp

        def urlopen_side_effect(req, timeout=10):
            url = req.full_url if hasattr(req, "full_url") else str(req)
            if "oauth2.googleapis.com" in url:
                return refresh_resp
            elif "googleapis.com/calendar" in url:
                auth = req.headers.get("Authorization") or req.headers.get("authorization")
                if "fresh_token" in auth:
                    return api_resp
                else:
                    raise urllib.error.HTTPError(url, 401, "Unauthorized", {}, None)
            raise ValueError(f"Unexpected URL {url}")

        with patch("urllib.request.urlopen", side_effect=urlopen_side_effect):
            events = cs.fetch_google_events(token_file=tmp_state["token"])
            assert len(events) == 1
            assert events[0]["title"] == "After Refresh"


class TestICSAndLocalEvents:
    def test_parse_ics_date(self):
        assert cs.parse_ics_date("20261125") == datetime.datetime(2026, 11, 25)
        assert cs.parse_ics_date("20261125T100000Z") == datetime.datetime(2026, 11, 25, 10, 0, 0)
        assert cs.parse_ics_date("") is None

    def test_fetch_ics_events_success(self):
        now_date = datetime.date.today().strftime("%Y%m%d")
        ics_text = f"""BEGIN:VCALENDAR
VERSION:2.0
BEGIN:VEVENT
UID:uid1@test
SUMMARY:Dentist Appointment
DTSTART:{now_date}T100000Z
DTEND:{now_date}T110000Z
LOCATION:Dental Clinic
TRIGGER:-PT30M
END:VEVENT
END:VCALENDAR"""
        mock_resp = MagicMock()
        mock_resp.read.return_value = ics_text.encode("utf-8")
        mock_resp.__enter__.return_value = mock_resp

        with patch("urllib.request.urlopen", return_value=mock_resp):
            events = cs.fetch_ics_events("https://example.com/calendar.ics")
            assert len(events) == 1
            e = events[0]
            assert e["title"] == "Dentist Appointment"
            assert e["location"] == "Dental Clinic"
            assert e["source"] == "ics"
            assert e["reminders"] == [{"method": "popup", "minutes": 30}]

    def test_fetch_local_events(self, tmp_state):
        local_data = [
            {
                "id": 12345,
                "title": "Local Task/Event",
                "date": datetime.date.today().isoformat(),
                "time": "3:00 PM",
                "location": "Home Office",
                "reminders": [{"method": "popup", "minutes": 10}]
            }
        ]
        with open(tmp_state["local"], "w") as f:
            json.dump(local_data, f)

        events = cs.fetch_local_events(local_file=tmp_state["local"])
        assert len(events) == 1
        e = events[0]
        assert e["title"] == "Local Task/Event"
        assert e["time"] == "3:00 PM"
        assert e["source"] == "local"
        assert e["isToday"] is True


class TestCLIInvocations:
    def test_cli_fetch_google_flag(self, tmp_state, capsys):
        token_data = {
            "access_token": "cli_token",
            "expiry": (datetime.datetime.now(datetime.timezone.utc) + datetime.timedelta(hours=1)).isoformat()
        }
        with open(tmp_state["token"], "w") as f:
            json.dump(token_data, f)

        mock_api_data = {
            "items": [
                {
                    "id": "cli_event_1",
                    "summary": "CLI Google Event",
                    "start": {"date": datetime.date.today().isoformat()}
                }
            ]
        }
        mock_resp = MagicMock()
        mock_resp.read.return_value = json.dumps(mock_api_data).encode("utf-8")
        mock_resp.__enter__.return_value = mock_resp

        with patch("urllib.request.urlopen", return_value=mock_resp):
            ret = cs.main([
                "--fetch-google",
                "--token-file", tmp_state["token"],
                "--output", tmp_state["output"]
            ])
            assert ret == 0

            # Check stdout
            captured = capsys.readouterr()
            out_json = json.loads(captured.out)
            assert len(out_json) == 1
            assert out_json[0]["title"] == "CLI Google Event"

            # Check output file on disk
            with open(tmp_state["output"], "r") as f:
                saved = json.load(f)
            assert len(saved) == 1
            assert saved[0]["title"] == "CLI Google Event"

    def test_cli_unified_fetch(self, tmp_state, capsys):
        # Setup local file
        local_data = [{"id": 99, "title": "Local Unified", "date": "2026-11-24", "time": "1:00 PM"}]
        with open(tmp_state["local"], "w") as f:
            json.dump(local_data, f)

        # Token does not exist -> Google fetch gracefully skipped
        ret = cs.main([
            "--token-file", tmp_state["token"], # does not exist
            "--local-file", tmp_state["local"],
            "--config", tmp_state["config"], # does not exist
            "--output", tmp_state["output"]
        ])
        assert ret == 0

        captured = capsys.readouterr()
        out_json = json.loads(captured.out)
        assert len(out_json) == 1
        assert out_json[0]["title"] == "Local Unified"
