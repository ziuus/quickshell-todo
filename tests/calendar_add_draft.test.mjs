import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";
import vm from "node:vm";

// Exercise the exact JavaScript functions embedded in the widget without
// starting Qt, Quickshell, any desktop session, or calendar processes.
const qml = readFileSync(new URL("../TodoWidget.qml", import.meta.url), "utf8");

function handler(name) {
  const pattern = new RegExp("^ {28}function " + name + "\\([^\\n]*\\) \\{[\\s\\S]*?^ {28}\\}", "m");
  const code = qml.match(pattern);
  assert.ok(code, "missing widget handler " + name);
  return code[0];
}

function fixture(title = "--") {
  const root = {
    eventAddError: "",
    selectedEventDate: "2026-12-26",
    selectedEventDateLabel: "Tomorrow",
    selectedEventTime: "10:00 AM",
    dateTimeSelectorOpen: true,
    getTodayString: () => "2026-12-25",
  };
  const eventTitleInput = { text: title };
  const addLocalEventProc = { running: false };
  const syncCalendarProc = { running: false };
  const context = { root, eventTitleInput, addLocalEventProc, syncCalendarProc };
  vm.createContext(context);
  vm.runInContext(handler("triggerAddEvent") + "\n" + handler("completeAddEvent"), context);
  return context;
}

test("draft remains until local mutation confirms", () => {
  const f = fixture();
  f.triggerAddEvent();
  assert.equal(f.addLocalEventProc.running, true);
  assert.equal(f.addLocalEventProc.eventTitle, "--");
  assert.equal(f.eventTitleInput.text, "--");
  assert.equal(f.root.selectedEventDate, "2026-12-26");
  assert.equal(f.root.selectedEventTime, "10:00 AM");
  assert.equal(f.syncCalendarProc.running, false);
});

test("busy guard does not overwrite active request or clear draft", () => {
  const f = fixture("First");
  f.triggerAddEvent();
  // In UI the parent add form is disabled; guard against a repeated signal.
  f.eventTitleInput.text = "Second";
  f.triggerAddEvent();
  assert.equal(f.addLocalEventProc.eventTitle, "First");
  assert.equal(f.eventTitleInput.text, "Second");
});

test("nonzero exit preserves full draft, exposes error, and never syncs", () => {
  const f = fixture("Retry me");
  f.triggerAddEvent();
  f.addLocalEventProc.running = false;
  f.completeAddEvent(1);
  assert.equal(f.eventTitleInput.text, "Retry me");
  assert.equal(f.root.selectedEventDate, "2026-12-26");
  assert.equal(f.root.selectedEventDateLabel, "Tomorrow");
  assert.equal(f.root.selectedEventTime, "10:00 AM");
  assert.equal(f.root.dateTimeSelectorOpen, true);
  assert.match(f.root.eventAddError, /draft was kept/);
  assert.equal(f.syncCalendarProc.running, false);
  f.triggerAddEvent();
  assert.equal(f.root.eventAddError, "");
  assert.equal(f.addLocalEventProc.running, true);
});

test("successful exit clears draft and requests refresh exactly then", () => {
  const f = fixture("Saved");
  f.triggerAddEvent();
  f.addLocalEventProc.running = false;
  f.completeAddEvent(0);
  assert.equal(f.eventTitleInput.text, "");
  assert.equal(f.root.selectedEventDate, "2026-12-25");
  assert.equal(f.root.selectedEventDateLabel, "Today");
  assert.equal(f.root.selectedEventTime, "All Day");
  assert.equal(f.root.dateTimeSelectorOpen, false);
  assert.equal(f.root.eventAddError, "");
  assert.equal(f.syncCalendarProc.running, true);
});

test("empty draft cannot start process", () => {
  const f = fixture("   ");
  f.triggerAddEvent();
  assert.equal(f.addLocalEventProc.running, false);
});

test("native binding routes process exit and exposes blocked state", () => {
  assert.match(qml, /onExited: \(exitCode, exitStatus\) => \{ eventAddRow\.completeAddEvent\(exitCode\) \}/);
  assert.match(qml, /enabled: !addLocalEventProc\.running/);
  assert.match(qml, /visible: addLocalEventProc\.running \|\| root\.eventAddError\.length > 0/);
  assert.match(qml, /"--add-local-json", JSON\.stringify\(\[eventTitle, eventDate, eventTime\]\)/);
});
