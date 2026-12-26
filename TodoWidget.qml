import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: root

    WlrLayershell.namespace: "quickshell-todo"
    // Bottom layer: desktop view only (sits directly on wallpaper, behind normal windows)
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    anchors {
        top: true
        right: true
    }
    
    margins {
        top: 56
        right: 28
    }

    implicitWidth: 360
    implicitHeight: Math.max(120, mainCard.height)

    color: "transparent"

    mask: Region {
        item: mainCard
    }

    // Theme Palette (Catppuccin Mocha Tonalspot)
    property color colSurface: "#4dffffff"
    property color colSurfaceLow: "#33ffffff"
    property color colSurfaceHigh: "#66ffffff"
    property color colSurfaceHighest: "#88ffffff"
    property color colText: "#1a1f18"
    property color colTextVariant: "#4d544b"
    property color colOutline: "#33000000"
    property color colOutlineVariant: "#20ffffff"
    property color colPrimary: "#3d6b38"
    property color colTextOnPrimary: "#ffffff"
    property color colTertiary: "#8c4a52"
    property color colSuccess: "#3d6b38"
    property color colError: "#ba1a1a"

    // Catppuccin Theme Flavors & Keybindings
    property string currentFlavor: "mocha"
    property var flavorList: ["mocha", "macchiato", "frappe", "latte"]
    property var defaultFlavors: ({
        "mocha": {
            "colSurface": "#cc1e1e2e", "colSurfaceLow": "#cc181825", "colSurfaceHigh": "#cc313244", "colSurfaceHighest": "#cc45475a",
            "colText": "#cdd6f4", "colTextVariant": "#a6adc8", "colOutline": "#585b70", "colOutlineVariant": "#313244",
            "colPrimary": "#a6e3a1", "colTextOnPrimary": "#11111b", "colTertiary": "#cba6f7", "colSuccess": "#a6e3a1", "colError": "#f38ba8"
        },
        "macchiato": {
            "colSurface": "#cc24273a", "colSurfaceLow": "#cc1e2030", "colSurfaceHigh": "#cc363a4f", "colSurfaceHighest": "#cc494d64",
            "colText": "#cad3f5", "colTextVariant": "#a5adcb", "colOutline": "#5b6078", "colOutlineVariant": "#363a4f",
            "colPrimary": "#a6da95", "colTextOnPrimary": "#181926", "colTertiary": "#c6a0f6", "colSuccess": "#a6da95", "colError": "#ee99a0"
        },
        "frappe": {
            "colSurface": "#cc303446", "colSurfaceLow": "#cc292c3c", "colSurfaceHigh": "#cc414559", "colSurfaceHighest": "#cc51576d",
            "colText": "#c6d0f5", "colTextVariant": "#a5adce", "colOutline": "#626880", "colOutlineVariant": "#414559",
            "colPrimary": "#a6d189", "colTextOnPrimary": "#232634", "colTertiary": "#ca9ee6", "colSuccess": "#a6d189", "colError": "#e78284"
        },
        "latte": {
            "colSurface": "#cceff1f5", "colSurfaceLow": "#cce6e9ef", "colSurfaceHigh": "#ccdce0e8", "colSurfaceHighest": "#ccbcc0cc",
            "colText": "#4c4f69", "colTextVariant": "#6c7086", "colOutline": "#acb0be", "colOutlineVariant": "#ccd0da",
            "colPrimary": "#40a02b", "colTextOnPrimary": "#eff1f5", "colTertiary": "#8839ef", "colSuccess": "#40a02b", "colError": "#d20f39"
        }
    })
    property var flavorPalettes: defaultFlavors

    // Selection & Keybindings State
    property int selectedIndex: -1
    property var defaultKeybinds: ({
        "nav_down": ["j", "Down"],
        "nav_up": ["k", "Up"],
        "toggle_done": ["Space"],
        "delete": ["d", "Delete"],
        "switch_view": ["Tab"],
        "escape": ["Escape", "Esc"],
        "focus_input": ["i"],
        "toggle_flavor": ["t"]
    })
    property var activeKeybinds: defaultKeybinds

    function matchesKey(event, bindSpec) {
        if (!bindSpec) return false
        var keys = Array.isArray(bindSpec) ? bindSpec : [bindSpec]
        for (var i = 0; i < keys.length; i++) {
            var k = String(keys[i]).toLowerCase().trim()
            if (event.text && event.text.toLowerCase() === k) return true
            if (k === "down" && event.key === Qt.Key_Down) return true
            if (k === "up" && event.key === Qt.Key_Up) return true
            if (k === "left" && event.key === Qt.Key_Left) return true
            if (k === "right" && event.key === Qt.Key_Right) return true
            if ((k === "space" || k === " ") && event.key === Qt.Key_Space) return true
            if ((k === "delete" || k === "del") && event.key === Qt.Key_Delete) return true
            if (k === "backspace" && event.key === Qt.Key_Backspace) return true
            if (k === "tab" && event.key === Qt.Key_Tab) return true
            if ((k === "escape" || k === "esc") && event.key === Qt.Key_Escape) return true
            if ((k === "return" || k === "enter") && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)) return true
        }
        return false
    }

    function applyFlavor(flavorName) {
        var p = (root.flavorPalettes && root.flavorPalettes[flavorName]) ? root.flavorPalettes[flavorName] : root.defaultFlavors[flavorName]
        if (p) {
            root.currentFlavor = flavorName
            applyThemeObject(p)
        }
    }

    function applyThemeObject(obj) {
        if (obj.colSurface) root.colSurface = obj.colSurface
        if (obj.colSurfaceLow) root.colSurfaceLow = obj.colSurfaceLow
        if (obj.colSurfaceHigh) root.colSurfaceHigh = obj.colSurfaceHigh
        if (obj.colSurfaceHighest) root.colSurfaceHighest = obj.colSurfaceHighest
        if (obj.colText) root.colText = obj.colText
        if (obj.colTextVariant) root.colTextVariant = obj.colTextVariant
        if (obj.colOutline) root.colOutline = obj.colOutline
        if (obj.colOutlineVariant) root.colOutlineVariant = obj.colOutlineVariant
        if (obj.colPrimary) root.colPrimary = obj.colPrimary
        if (obj.colTextOnPrimary) root.colTextOnPrimary = obj.colTextOnPrimary
        if (obj.colTertiary) root.colTertiary = obj.colTertiary
        if (obj.colSuccess) root.colSuccess = obj.colSuccess
        if (obj.colError) root.colError = obj.colError
    }

    function cycleFlavor() {
        var idx = root.flavorList.indexOf(root.currentFlavor)
        var nextIdx = (idx + 1) % root.flavorList.length
        var nextFlavor = root.flavorList[nextIdx]
        root.applyFlavor(nextFlavor)
        saveThemeFlavorProc.flavor = nextFlavor
        saveThemeFlavorProc.running = true
    }

    function handleKeyNavigation(event) {
        if (inputField.activeFocus || icalUrlInput.activeFocus || eventTitleInput.activeFocus) {
            if (event.key === Qt.Key_Escape) {
                inputField.focus = false
                eventTitleInput.focus = false
                icalUrlInput.focus = false
                mainCard.forceActiveFocus()
                event.accepted = true
            }
            return
        }

        if (root.matchesKey(event, root.activeKeybinds.nav_down)) {
            if (root.currentMainTab === "tasks") {
                if (taskModel.count > 0) {
                    root.selectedIndex = (root.selectedIndex < 0) ? 0 : Math.min(taskModel.count - 1, root.selectedIndex + 1)
                    event.accepted = true
                }
            } else if (root.currentMainTab === "agenda") {
                if (agendaModel.count > 0) {
                    root.selectedIndex = (root.selectedIndex < 0) ? 0 : Math.min(agendaModel.count - 1, root.selectedIndex + 1)
                    event.accepted = true
                }
            }
        } else if (root.matchesKey(event, root.activeKeybinds.nav_up)) {
            if (root.currentMainTab === "tasks") {
                if (taskModel.count > 0) {
                    root.selectedIndex = (root.selectedIndex < 0) ? taskModel.count - 1 : Math.max(0, root.selectedIndex - 1)
                    event.accepted = true
                }
            } else if (root.currentMainTab === "agenda") {
                if (agendaModel.count > 0) {
                    root.selectedIndex = (root.selectedIndex < 0) ? agendaModel.count - 1 : Math.max(0, root.selectedIndex - 1)
                    event.accepted = true
                }
            }
        } else if (root.matchesKey(event, root.activeKeybinds.toggle_done)) {
            if (root.currentMainTab === "tasks") {
                if (root.selectedIndex >= 0 && root.selectedIndex < taskModel.count) {
                    var rawIdx = taskModel.get(root.selectedIndex).rawIndex
                    root.toggleTask(rawIdx)
                    event.accepted = true
                }
            }
        } else if (root.matchesKey(event, root.activeKeybinds.delete)) {
            if (root.currentMainTab === "tasks") {
                if (root.selectedIndex >= 0 && root.selectedIndex < taskModel.count) {
                    var delRawIdx = taskModel.get(root.selectedIndex).rawIndex
                    root.deleteTask(delRawIdx)
                    if (root.selectedIndex >= taskModel.count) {
                        root.selectedIndex = taskModel.count - 1
                    }
                    event.accepted = true
                }
            } else if (root.currentMainTab === "agenda") {
                if (root.selectedIndex >= 0 && root.selectedIndex < agendaModel.count) {
                    var ev = agendaModel.get(root.selectedIndex)
                    if (ev.source === "local" && ev.eventId) {
                        deleteLocalEventProc.eventId = ev.eventId
                        deleteLocalEventProc.running = true
                        if (root.selectedIndex >= agendaModel.count - 1) {
                            root.selectedIndex = Math.max(0, agendaModel.count - 2)
                        }
                        event.accepted = true
                    }
                }
            }
        } else if (root.matchesKey(event, root.activeKeybinds.switch_view)) {
            root.currentMainTab = (root.currentMainTab === "tasks" ? "agenda" : "tasks")
            root.selectedIndex = -1
            event.accepted = true
        } else if (root.matchesKey(event, root.activeKeybinds.escape)) {
            if (root.dateTimeSelectorOpen) {
                root.dateTimeSelectorOpen = false
                event.accepted = true
            } else if (root.calendarSettingsOpen) {
                root.calendarSettingsOpen = false
                event.accepted = true
            } else if (root.selectedIndex >= 0) {
                root.selectedIndex = -1
                event.accepted = true
            }
        } else if (root.matchesKey(event, root.activeKeybinds.focus_input)) {
            if (root.currentMainTab === "tasks") {
                inputField.forceActiveFocus()
                event.accepted = true
            } else if (root.currentMainTab === "agenda") {
                eventTitleInput.forceActiveFocus()
                event.accepted = true
            }
        } else if (root.matchesKey(event, root.activeKeybinds.toggle_flavor)) {
            root.cycleFlavor()
            event.accepted = true
        }
    }

    // Primary Tab: "tasks" | "agenda"
    property string currentMainTab: "tasks"

    // Tasks State
    property bool nextTaskIsDaily: false
    property string activeFilter: "all"     // "all" | "active" | "done"
    property var masterList: []
    property string lastResetDate: ""
    property bool todoLoaded: false
    property bool todoWriteInFlight: false
    property string todoQueuedPayload: ""
    property string todoError: ""

    // Agenda State
    property string agendaFilter: "today" // "today" | "upcoming" | "all"
    property var allEvents: []
    property string selectedEventDate: getTodayString()
    property string selectedEventDateLabel: "Today"
    property string selectedEventTime: "All Day"
    property bool dateTimeSelectorOpen: false
    property bool calendarSettingsOpen: false
    property string savedIcalUrl: ""
    property string eventAddError: ""

    Shortcut {
        sequence: "Ctrl+R"
        enabled: root.currentMainTab === "tasks"
        onActivated: {
            root.nextTaskIsDaily = !root.nextTaskIsDaily
            inputField.forceActiveFocus()
        }
    }

    function getTodayString() {
        var d = new Date()
        return d.getFullYear() + "-" + String(d.getMonth() + 1).padStart(2, '0') + "-" + String(d.getDate()).padStart(2, '0')
    }

    function getUpcomingDays() {
        var list = []
        var dayNames = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
        var now = new Date()
        for (var i = 0; i < 8; i++) {
            var d = new Date(now.getTime() + i * 24 * 60 * 60 * 1000)
            var yyyy = d.getFullYear()
            var mm = String(d.getMonth() + 1).padStart(2, '0')
            var dd = String(d.getDate()).padStart(2, '0')
            var iso = yyyy + "-" + mm + "-" + dd
            var label = i === 0 ? "Today" : (i === 1 ? "Tomorrow" : (dayNames[d.getDay()] + " " + d.getDate()))
            list.push({ "iso": iso, "label": label })
        }
        return list
    }

    // Midnight rollover & periodic check timer (checks every 30 seconds)
    Timer {
        id: dayRolloverTimer
        interval: 60000
        running: true
        repeat: true
        onTriggered: {
            root.checkDayRollover()
            if (!themeProc.running) themeProc.running = true
        }
    }

    Timer {
        id: wallpaperWatcherTimer
        interval: 10000
        running: true
        repeat: true
        onTriggered: {
            if (!themeProc.running) themeProc.running = true
        }
    }

    // --- Process Handlers for Tasks ---
    Component.onCompleted: {
        root.beginTodoRead()
        syncCalendarProc.running = true
        readCalendarConfigProc.running = true
    }

    Process {
        id: themeProc
        running: true
        command: ["bash", "-c", "python3 ~/.local/bin/sync-wallpaper-theme.py >/dev/null 2>&1; cat \"${XDG_CONFIG_HOME:-$HOME/.config}/quickshell-todo-widget/theme.json\" \"./theme.json\" 2>/dev/null | tr -d '\n'"]
        stdout: SplitParser {
            onRead: data => {
                if (data && data.trim().length > 0) {
                    try {
                        var theme = JSON.parse(data)
                        if (theme.flavors) {
                            root.flavorPalettes = theme.flavors
                            var flav = theme.activeFlavor || root.currentFlavor
                            root.applyFlavor(flav)
                        } else {
                            root.applyThemeObject(theme)
                        }
                    } catch (e) {
                        console.log("Error parsing theme.json:", e)
                    }
                }
            }
        }
    }

    Process {
        id: saveThemeFlavorProc
        property string flavor: ""
        command: [
            "python3", "-c",
            "import json, os, sys; p=os.path.expanduser('~/.config/quickshell-todo-widget/theme.json'); os.makedirs(os.path.dirname(p), exist_ok=True); data=json.load(open(p)) if os.path.exists(p) else {}; data['activeFlavor']=sys.argv[1]; json.dump(data, open(p, 'w'), indent=2)",
            flavor
        ]
    }

    Process {
        id: readKeybindsProc
        running: true
        command: [
            "bash", "-c",
            "cat \"${XDG_CONFIG_HOME:-$HOME/.config}/quickshell-todo-widget/keybinds.json\" \"./keybinds.json\" 2>/dev/null | tr -d '\n'"
        ]
        stdout: SplitParser {
            onRead: data => {
                if (data && data.trim().length > 0) {
                    try {
                        var parsed = JSON.parse(data)
                        var merged = Object.assign({}, root.defaultKeybinds)
                        for (var k in parsed) {
                            if (parsed.hasOwnProperty(k) && parsed[k]) {
                                merged[k] = parsed[k]
                            }
                        }
                        root.activeKeybinds = merged
                    } catch (e) {
                        console.log("Error parsing keybinds.json:", e)
                    }
                }
            }
        }
    }

    function todoCommand(args) {
        var helper = decodeURIComponent(Qt.resolvedUrl("todo_state.py").toString().replace(/^file:\/\//, ""))
        return ["python3", helper].concat(args)
    }

    function beginTodoRead() {
        if (readProc.running || root.todoLoaded) return
        readProc.output = ""
        root.todoError = ""
        readProc.running = true
    }

    function completeTodoRead(exitCode) {
        if (exitCode !== 0) {
            root.todoError = "Could not read tasks. Existing file was kept. Retry after checking it."
            return
        }
        try {
            var parsed = JSON.parse(readProc.output)
            var curDate = root.getTodayString()
            var rawList = []
            var fileResetDate = ""

            if (Array.isArray(parsed)) {
                rawList = parsed
                fileResetDate = ""
            } else if (parsed && typeof parsed === "object") {
                fileResetDate = parsed.lastResetDate || ""
                if (Array.isArray(parsed.tasks)) {
                    rawList = parsed.tasks
                } else if (Array.isArray(parsed.master)) {
                    rawList = parsed.master
                } else {
                    if (Array.isArray(parsed.today)) {
                        rawList = rawList.concat(parsed.today.map(t => ({ text: typeof t === "string" ? t : t.text, done: t.done, type: "today", lastCompletedDate: t.lastCompletedDate || "" })))
                    }
                    if (Array.isArray(parsed.daily)) {
                        rawList = rawList.concat(parsed.daily.map(t => ({ text: typeof t === "string" ? t : t.text, done: t.done, type: "daily", lastCompletedDate: t.lastCompletedDate || "" })))
                    }
                }
            }

            var isDifferentDay = (fileResetDate !== "" && fileResetDate !== curDate)
            var isLegacyFile = (fileResetDate === "")
            var list = []

            for (var i = 0; i < rawList.length; i++) {
                var item = rawList[i]
                var textVal = item.text || item
                var typeVal = item.type || "today"
                var doneVal = !!item.done
                var lastComp = item.lastCompletedDate || ""

                if (typeVal === "daily") {
                    if (doneVal) {
                        if (lastComp && lastComp !== curDate) {
                            doneVal = false
                            lastComp = ""
                        } else if (!lastComp && (isDifferentDay || isLegacyFile)) {
                            doneVal = false
                            lastComp = ""
                        }
                    }
                    list.push({
                        text: textVal,
                        done: doneVal,
                        type: "daily",
                        lastCompletedDate: lastComp
                    })
                } else {
                    if ((isDifferentDay || isLegacyFile) && doneVal && lastComp && lastComp !== curDate) {
                        // prune completed one-off task from previous day
                    } else {
                        list.push({
                            text: textVal,
                            done: doneVal,
                            type: "today",
                            lastCompletedDate: lastComp
                        })
                    }
                }
            }

            root.masterList = list
            root.lastResetDate = curDate
            root.todoLoaded = true
            root.todoError = ""

            if (isDifferentDay || isLegacyFile) {
                root.saveTodos()
            }
            root.syncTaskModel()
        } catch (e) {
            root.todoLoaded = false
            root.todoError = "Could not parse tasks. Existing file was kept."
        }
    }

    Process {
        id: readProc
        property string output: ""
        command: root.todoCommand(["--read"])
        stdout: SplitParser {
            onRead: data => { readProc.output = data }
        }
        onExited: (exitCode, exitStatus) => { root.completeTodoRead(exitCode) }
    }

    Process {
        id: writeProc
        property string content: "{}"
        command: root.todoCommand(["--save-json", content])
        onExited: (exitCode, exitStatus) => { root.completeTodoSave(exitCode) }
    }

    function checkDayRollover() {
        if (!root.todoLoaded) return
        var curDate = getTodayString()
        if (root.lastResetDate === curDate) return

        console.log("[TodoWidget] Date rollover detected! " + root.lastResetDate + " -> " + curDate)
        var changed = false
        var newList = []

        for (var i = 0; i < masterList.length; i++) {
            var t = masterList[i]
            if (t.type === "daily") {
                if (t.done && t.lastCompletedDate !== curDate) {
                    t.done = false
                    t.lastCompletedDate = ""
                    changed = true
                }
                newList.push(t)
            } else {
                if (t.done && root.lastResetDate && root.lastResetDate !== curDate) {
                    changed = true
                } else {
                    newList.push(t)
                }
            }
        }

        root.lastResetDate = curDate
        masterList = newList
        saveTodos()
        syncTaskModel()

        root.selectedEventDate = curDate
        syncCalendarProc.running = true
    }

    function saveTodos() {
        if (!root.todoLoaded) return
        var curDate = getTodayString()
        root.lastResetDate = curDate
        root.todoQueuedPayload = JSON.stringify({
            "lastResetDate": curDate,
            "tasks": masterList
        })
        root.flushTodoSave()
    }

    function flushTodoSave() {
        if (!root.todoLoaded || root.todoWriteInFlight || writeProc.running || !root.todoQueuedPayload) return
        writeProc.content = root.todoQueuedPayload
        root.todoQueuedPayload = ""
        root.todoWriteInFlight = true
        writeProc.running = true
    }

    function completeTodoSave(exitCode) {
        root.todoWriteInFlight = false
        if (exitCode !== 0) {
            if (!root.todoQueuedPayload) root.todoQueuedPayload = writeProc.content
            root.todoError = "Tasks not saved. Changes are kept in memory. Retry save."
            return
        }
        root.todoError = ""
        if (root.todoQueuedPayload) Qt.callLater(root.flushTodoSave)
    }

    function syncTaskModel() {
        taskModel.clear()
        for (var i = 0; i < masterList.length; i++) {
            var item = masterList[i]
            var matches = true
            if (activeFilter === "active" && item.done) matches = false
            if (activeFilter === "done" && !item.done) matches = false
            if (activeFilter === "daily" && item.type !== "daily") matches = false

            if (matches) {
                taskModel.append({
                    "text": item.text,
                    "done": item.done,
                    "rawIndex": i,
                    "type": item.type || "today"
                })
            }
        }
    }

    function toggleTask(rawIndex) {
        if (!root.todoLoaded) return
        if (rawIndex >= 0 && rawIndex < masterList.length) {
            var curDate = getTodayString()
            var temp = masterList
            var item = temp[rawIndex]
            item.done = !item.done
            if (item.done) {
                item.lastCompletedDate = curDate
            } else {
                item.lastCompletedDate = ""
            }
            masterList = temp
            saveTodos()
            syncTaskModel()
        }
    }

    function toggleRecurring(rawIndex) {
        if (!root.todoLoaded) return
        if (rawIndex >= 0 && rawIndex < masterList.length) {
            var curDate = getTodayString()
            var temp = masterList
            var item = temp[rawIndex]
            item.type = (item.type === "daily") ? "today" : "daily"
            if (item.type === "daily" && item.done && !item.lastCompletedDate) {
                item.lastCompletedDate = curDate
            }
            masterList = temp
            saveTodos()
            syncTaskModel()
        }
    }

    function deleteTask(rawIndex) {
        if (!root.todoLoaded) return
        console.log("deleteTask triggered! rawIndex: " + rawIndex)
        if (rawIndex >= 0 && rawIndex < masterList.length) {
            var temp = masterList
            temp.splice(rawIndex, 1)
            masterList = temp
            saveTodos()
            syncTaskModel()
        }
    }

    function addTask(text, type) {
        if (!root.todoLoaded || !text.trim()) return false
        console.log("addTask triggered! text: " + text + " type: " + type)
        var temp = masterList
        temp.push({
            "text": text,
            "done": false,
            "type": type,
            "lastCompletedDate": ""
        })
        masterList = temp
        saveTodos()
        syncTaskModel()
        return true
    }


    function countPending() {
        var c = 0
        for (var i = 0; i < masterList.length; i++) {
            if (!masterList[i].done) c++
        }
        return c
    }

    // Use the same helper and path rules for sync, local mutations and reads.
    function calendarCommand(args) {
        var helper = decodeURIComponent(Qt.resolvedUrl("calendar_sync.py").toString().replace(/^file:\/\//, ""))
        return ["bash", "-c",
                'helper="$1"; shift; for p in "$helper" "${XDG_CONFIG_HOME:-$HOME/.config}/quickshell-todo-widget/calendar_sync.py" "./calendar_sync.py"; do if [ -n "$p" ] && [ -f "$p" ]; then exec python3 "$p" "$@"; fi; done; exit 1',
                "bash", helper].concat(args)
    }

    // --- Process Handlers for Agenda & Google Calendar ---
    Process {
        id: syncCalendarProc
        command: root.calendarCommand([])
        onExited: readEventsProc.running = true
    }

    Process {
        id: readEventsProc
        command: root.calendarCommand(["--read-output"])
        stdout: SplitParser {
            onRead: data => {
                if (data && data.trim().length > 0) {
                    try {
                        root.allEvents = JSON.parse(data)
                        root.syncAgendaModel()
                    } catch (e) {
                        root.syncAgendaModel()
                    }
                } else {
                    root.syncAgendaModel()
                }
            }
        }
    }

    Process {
        id: addLocalEventProc
        property string eventTitle: ""
        property string eventDate: ""
        property string eventTime: ""
        // A single JSON argument handles arbitrary titles, including "--".
        command: root.calendarCommand(["--add-local-json", JSON.stringify([eventTitle, eventDate, eventTime])])
        onExited: (exitCode, exitStatus) => { eventAddRow.completeAddEvent(exitCode) }
    }

    Process {
        id: deleteLocalEventProc
        property int eventId: 0
        command: root.calendarCommand(["--delete-local", String(eventId)])
        onExited: (exitCode, exitStatus) => { if (exitCode === 0) syncCalendarProc.running = true }
    }

    Process {
        id: readCalendarConfigProc
        command: root.calendarCommand(["--read-ics-url"])
        stdout: SplitParser {
            onRead: data => {
                if (data !== undefined && data !== null) {
                    root.savedIcalUrl = data.trim()
                }
            }
        }
    }

    Process {
        id: saveCalendarConfigProc
        property string icsUrl: ""
        command: root.calendarCommand(["--save-ics-url", icsUrl])
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) return
            root.savedIcalUrl = icsUrl.trim()
            syncCalendarProc.running = true
        }
    }

    function syncAgendaModel() {
        agendaModel.clear()
        for (var i = 0; i < allEvents.length; i++) {
            var ev = allEvents[i]
            var matches = true
            if (agendaFilter === "today" && !ev.isToday) matches = false
            if (agendaFilter === "upcoming" && ev.isToday) matches = false

            if (matches) {
                var remStr = ""
                if (ev.reminders) {
                    if (Array.isArray(ev.reminders)) {
                        remStr = ev.reminders.map(function(r) {
                            return (typeof r === 'object' && r !== null) ? (r.minutes ? r.minutes + 'm' : 'default') : String(r)
                        }).join(", ")
                    } else {
                        remStr = String(ev.reminders)
                    }
                }
                agendaModel.append({
                    "title": ev.title,
                    "dateDisplay": ev.dateDisplay || ev.date,
                    "time": ev.time || "All Day",
                    "location": ev.location || "",
                    "reminders": remStr,
                    "isToday": ev.isToday,
                    "source": ev.source,
                    "eventId": ev.id || 0
                })
            }
        }
    }

    function countEvents(filterKey) {
        var count = 0
        for (var i = 0; i < allEvents.length; i++) {
            if (filterKey === "today" && allEvents[i].isToday) count++
            else if (filterKey === "upcoming" && !allEvents[i].isToday) count++
            else if (filterKey === "all") count++
        }
        return count
    }

    ListModel { id: taskModel }
    ListModel { id: agendaModel }

    // Outer Shell Card
    Rectangle {
        id: mainCard
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: Math.min(620, cardLayout.implicitHeight + 28)
        radius: 20
        color: root.colSurface
        border.color: root.colOutlineVariant
        border.width: 1
        clip: true
        focus: true
        Keys.onPressed: function(event) { root.handleKeyNavigation(event) }

        ColumnLayout {
            id: cardLayout
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 14
            spacing: 12

            // ==========================================
            // Master Navigation: Sliding Pill Switcher + Flavor Button
            // ==========================================
            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Rectangle {
                    Layout.fillWidth: true
                    height: 38
                    radius: 12
                    color: root.colSurfaceLow

                    // Animated sliding background pill
                    Rectangle {
                        id: slidingPill
                        x: root.currentMainTab === "tasks" ? 3 : Math.floor(parent.width / 2) + 1
                        y: 3
                        width: Math.floor(parent.width / 2) - 4
                        height: parent.height - 6
                        radius: 9
                        color: root.currentMainTab === "tasks" ? root.colPrimary : root.colTertiary

                        Behavior on x {
                            NumberAnimation { duration: 240; easing.type: Easing.OutCubic }
                        }
                        Behavior on color {
                            ColorAnimation { duration: 200; easing.type: Easing.OutCubic }
                        }
                    }

                    RowLayout {
                        anchors.fill: parent
                        spacing: 0

                        // Tasks Tab Pill
                        Rectangle {
                            color: "transparent"
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            RowLayout {
                                anchors.centerIn: parent
                                spacing: 6
                                Text {
                                    text: "task_alt"
                                    font.family: "Material Symbols Rounded"
                                    font.pixelSize: 16
                                    color: root.currentMainTab === "tasks" ? root.colTextOnPrimary : root.colTextVariant
                                }
                                Text {
                                    text: "Tasks"
                                    font.pixelSize: 13
                                    font.bold: true
                                    color: root.currentMainTab === "tasks" ? root.colTextOnPrimary : root.colTextVariant
                                }
                                Rectangle {
                                    width: 18
                                    height: 18
                                    radius: 9
                                    color: root.currentMainTab === "tasks" ? root.colTextOnPrimary : root.colSurfaceHigh
                                    Text {
                                        anchors.centerIn: parent
                                        text: String(root.countPending())
                                        font.pixelSize: 10
                                        font.bold: true
                                        color: root.currentMainTab === "tasks" ? root.colPrimary : root.colTextVariant
                                    }
                                }
                            }

                            TapHandler {
                                cursorShape: Qt.PointingHandCursor
                                onTapped: root.currentMainTab = "tasks"
                            }
                        }

                        // Agenda / Calendar Tab Pill
                        Rectangle {
                            color: "transparent"
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            RowLayout {
                                anchors.centerIn: parent
                                spacing: 6
                                Text {
                                    text: "calendar_month"
                                    font.family: "Material Symbols Rounded"
                                    font.pixelSize: 16
                                    color: root.currentMainTab === "agenda" ? root.colTextOnPrimary : root.colTextVariant
                                }
                                Text {
                                    text: "Calendar"
                                    font.pixelSize: 13
                                    font.bold: true
                                    color: root.currentMainTab === "agenda" ? root.colTextOnPrimary : root.colTextVariant
                                }
                                Rectangle {
                                    width: 18
                                    height: 18
                                    radius: 9
                                    color: root.currentMainTab === "agenda" ? root.colTextOnPrimary : root.colSurfaceHigh
                                    Text {
                                        anchors.centerIn: parent
                                        text: String(root.countEvents("all"))
                                        font.pixelSize: 10
                                        font.bold: true
                                        color: root.currentMainTab === "agenda" ? root.colTertiary : root.colTextVariant
                                    }
                                }
                            }

                            TapHandler {
                                cursorShape: Qt.PointingHandCursor
                                onTapped: root.currentMainTab = "agenda"
                            }
                        }
                    }
                }

                // Flavor Toggle Button
                Rectangle {
                    id: flavorBtn
                    Layout.preferredWidth: 38
                    Layout.preferredHeight: 38
                    radius: 12
                    color: flavorHover.hovered ? root.colSurfaceHighest : root.colSurfaceLow
                    border.color: flavorHover.hovered ? root.colOutline : root.colOutlineVariant
                    border.width: 1
                    scale: flavorTap.pressed ? 0.92 : (flavorHover.hovered ? 1.05 : 1.0)

                    ToolTip.visible: flavorHover.hovered
                    ToolTip.text: "Theme: Catppuccin " + root.currentFlavor.charAt(0).toUpperCase() + root.currentFlavor.slice(1) + " (Click to cycle)"
                    ToolTip.delay: 250

                    Text {
                        anchors.centerIn: parent
                        text: "palette"
                        font.family: "Material Symbols Rounded"
                        font.pixelSize: 18
                        color: root.colTertiary
                    }

                    TapHandler {
                        id: flavorTap
                        onTapped: root.cycleFlavor()
                    }
                    HoverHandler {
                        id: flavorHover
                        cursorShape: Qt.PointingHandCursor
                    }
                }
            }

            // ==========================================
            // Sliding Views Container
            // ==========================================
            Item {
                id: slidingContainer
                Layout.fillWidth: true
                Layout.preferredHeight: Math.max(1, (root.currentMainTab === "tasks" ? tasksViewCol.implicitHeight : agendaViewCol.implicitHeight))
                height: Layout.preferredHeight
                clip: true

                Behavior on Layout.preferredHeight {
                    NumberAnimation {
                        duration: 280
                        easing.type: Easing.OutCubic
                    }
                }

                Item {
                    id: slideTrack
                    x: root.currentMainTab === "tasks" ? 0 : -slidingContainer.width
                    y: 0
                    width: slidingContainer.width * 2
                    height: Math.max(tasksViewCol.implicitHeight, agendaViewCol.implicitHeight)

                    Behavior on x {
                        NumberAnimation {
                            duration: 280
                            easing.type: Easing.OutCubic
                        }
                    }

                    // ------------------------------------------
                    // Page 1: Tasks (Today / Daily)
                    // ------------------------------------------
                    Item {
                        id: tasksPage
                        x: 0
                        y: 0
                        width: slidingContainer.width
                        height: tasksViewCol.implicitHeight
                        enabled: root.currentMainTab === "tasks"

                        ColumnLayout {
                            id: tasksViewCol
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        visible: !root.todoLoaded || root.todoWriteInFlight || root.todoQueuedPayload.length > 0 || root.todoError.length > 0
                        Text {
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                            text: root.todoError || (!root.todoLoaded ? "Loading tasks..." : "Saving task changes...")
                            color: root.todoError ? root.colError : root.colTextVariant
                            font.pixelSize: 11
                        }
                        Button {
                            visible: root.todoError.length > 0
                            enabled: !root.todoWriteInFlight && !readProc.running
                            text: root.todoLoaded ? "Retry save" : "Retry load"
                            onClicked: root.todoLoaded ? root.flushTodoSave() : root.beginTodoRead()
                        }
                    }

                    // Filter Icon Pills: All | Active | Done | Daily
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Repeater {
                            model: [
                                { "key": "all", "icon": "format_list_bulleted", "label": "All Tasks" },
                                { "key": "active", "icon": "radio_button_unchecked", "label": "Active Tasks" },
                                { "key": "done", "icon": "check_circle", "label": "Done Tasks" },
                                { "key": "daily", "icon": "autorenew", "label": "Daily Habits" }
                            ]
                            delegate: Rectangle {
                                Layout.fillWidth: true
                                height: 28
                                radius: 8
                                color: root.activeFilter === modelData.key ? root.colSurfaceHighest : (filterHover.hovered ? root.colSurfaceHigh : "transparent")
                                border.color: root.activeFilter === modelData.key ? root.colPrimary : "transparent"
                                border.width: 1

                                Behavior on color { ColorAnimation { duration: 120 } }
                                Behavior on border.color { ColorAnimation { duration: 120 } }

                                ToolTip.visible: filterHover.hovered
                                ToolTip.text: modelData.label
                                ToolTip.delay: 300

                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.icon
                                    font.family: "Material Symbols Rounded"
                                    font.pixelSize: 15
                                    color: root.activeFilter === modelData.key ? root.colPrimary : (filterHover.hovered ? root.colText : root.colOutline)
                                }

                                TapHandler {
                                    onTapped: {
                                        root.activeFilter = modelData.key
                                        root.syncTaskModel()
                                    }
                                }

                                HoverHandler {
                                    id: filterHover
                                    cursorShape: Qt.PointingHandCursor
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: 1
                        color: root.colOutlineVariant
                    }
                    // Super Cool Empty State
                    Item {
                        Layout.fillWidth: true
                        implicitHeight: 180
                        visible: taskModel.count === 0

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 12

                            Text {
                                id: emptyIconTasks
                                text: "task_alt"
                                font.family: "Material Symbols Rounded"
                                font.pixelSize: 56
                                color: root.colPrimary
                                Layout.alignment: Qt.AlignHCenter
                            }
                            
                            Text {
                                text: "You're all caught up!"
                                font.pixelSize: 15
                                font.bold: true
                                color: root.colText
                                Layout.alignment: Qt.AlignHCenter
                            }
                            
                            Text {
                                text: "Enjoy the peace, or add a new task below."
                                font.pixelSize: 12
                                color: root.colTextVariant
                                Layout.alignment: Qt.AlignHCenter
                            }
                        }
                    }



                    // Task List View
                    ListView {
                        id: taskListView
                        Layout.fillWidth: true
                        implicitHeight: contentHeight
                        visible: taskModel.count > 0
                        clip: false
                        add: Transition {
                            ParallelAnimation {
                                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 350; easing.type: Easing.OutExpo }
                                NumberAnimation { property: "x"; from: -20; to: 0; duration: 350; easing.type: Easing.OutExpo }
                            }
                        }
                        remove: Transition {
                            ParallelAnimation {
                                NumberAnimation { property: "opacity"; to: 0; duration: 250; easing.type: Easing.InCubic }
                                NumberAnimation { property: "scale"; to: 0.8; duration: 250; easing.type: Easing.InCubic }
                            }
                        }
                        displaced: Transition {
                            NumberAnimation { properties: "x,y"; duration: 300; easing.type: Easing.OutExpo }
                        }

                        spacing: 6
                        interactive: false
                        model: taskModel

                        delegate: Item {
                            id: taskItemWrapper
                            width: taskListView.width
                            height: 42
                            clip: true

                            // Underneath: Red Slide-to-Delete background reveal
                            Rectangle {
                                anchors.fill: parent
                                radius: 9
                                color: root.colError
                                opacity: Math.min(1.0, Math.abs(taskCard.x) / 60)

                                RowLayout {
                                    anchors.right: parent.right
                                    anchors.rightMargin: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 6

                                    Text {
                                        text: "delete"
                                        font.family: "Material Symbols Rounded"
                                        font.pixelSize: 18
                                        color: "#2a1526"
                                    }
                                    Text {
                                        text: taskCard.x < -80 ? "Release to delete" : "Slide to delete"
                                        font.pixelSize: 11
                                        font.bold: true
                                        color: "#2a1526"
                                    }
                                }
                            }

                            // Top: Draggable Task Card
                            Rectangle {
                                id: taskCard
                                width: parent.width
                                height: parent.height
                                radius: 9
                                color: root.selectedIndex === index ? root.colSurfaceHighest : (taskHover.hovered ? root.colSurfaceHighest : (model.done ? root.colSurfaceLow : root.colSurfaceHigh))
                                border.color: root.selectedIndex === index ? root.colPrimary : (taskHover.hovered ? root.colOutline : (model.done ? "transparent" : root.colOutlineVariant))
                                border.width: root.selectedIndex === index ? 2 : 1
                                scale: root.selectedIndex === index ? 1.012 : (taskHover.hovered ? 1.008 : 1.0)

                                Behavior on color { ColorAnimation { duration: 180; easing.type: Easing.OutQuad } }
                                Behavior on border.color { ColorAnimation { duration: 180; easing.type: Easing.OutQuad } }
                                Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutQuad } }

                                TapHandler {
                                    onTapped: root.selectedIndex = index
                                }

                                DragHandler {
                                    id: dragHandler
                                    target: taskCard
                                    xAxis.maximum: 0
                                    xAxis.minimum: -taskItemWrapper.width
                                    yAxis.enabled: false

                                    onActiveChanged: {
                                        if (!active) {
                                            if (taskCard.x < -80) {
                                                deleteAnim.start()
                                            } else {
                                                snapAnim.start()
                                            }
                                        }
                                    }
                                }

                                NumberAnimation {
                                    id: snapAnim
                                    target: taskCard
                                    property: "x"
                                    to: 0
                                    duration: 320
                                    easing.type: Easing.OutBack
                                    easing.overshoot: 1.1
                                }

                                SequentialAnimation {
                                    id: deleteAnim
                                    ParallelAnimation {
                                        NumberAnimation { target: taskCard; property: "x"; to: -taskItemWrapper.width; duration: 220; easing.type: Easing.InQuad }
                                        NumberAnimation { target: taskCard; property: "opacity"; to: 0; duration: 200 }
                                    }
                                    ScriptAction {
                                        script: root.deleteTask(model.rawIndex)
                                    }
                                }

                                HoverHandler { id: taskHover }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 12
                                    anchors.rightMargin: 14
                                    spacing: 10

                                    // Animated Bouncy Checkbox
                                    Rectangle {
                                        id: checkBg
                                        Layout.preferredWidth: 20
                                        Layout.preferredHeight: 20
                                        radius: 6
                                        color: model.done ? root.colSuccess : (checkHover.hovered ? root.colSurfaceHighest : "transparent")
                                        border.color: model.done ? root.colSuccess : (checkHover.hovered ? root.colTextVariant : root.colOutline)
                                        border.width: 1.5
                                        scale: model.done ? 1.0 : (checkHover.hovered ? 1.1 : 1.0)

                                        Behavior on color { ColorAnimation { duration: 180; easing.type: Easing.OutQuad } }
                                        Behavior on border.color { ColorAnimation { duration: 180; easing.type: Easing.OutQuad } }
                                        Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 1.5 } }

                                        Text {
                                            anchors.centerIn: parent
                                            text: "✓"
                                            font.pixelSize: 12
                                            font.bold: true
                                            color: "#162319"
                                            opacity: model.done ? 1 : 0
                                            scale: model.done ? 1 : 0.5

                                            Behavior on opacity { NumberAnimation { duration: 150 } }
                                            Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                                        }

                                        TapHandler {
                                            onTapped: root.toggleTask(model.rawIndex)
                                        }
                                        HoverHandler {
                                            id: checkHover
                                            cursorShape: Qt.PointingHandCursor
                                        }
                                    }

                                    // Daily recurring toggle badge
                                    Rectangle {
                                        Layout.preferredWidth: 20
                                        Layout.preferredHeight: 20
                                        radius: 4
                                        color: model.type === "daily" ? Qt.alpha(root.colTertiary, 0.2) : (habitHover.hovered ? root.colSurfaceHighest : "transparent")
                                        scale: habitHover.hovered ? 1.1 : 1.0

                                        Behavior on color { ColorAnimation { duration: 160 } }
                                        Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }

                                        Text {
                                            anchors.centerIn: parent
                                            text: "↻"
                                            font.pixelSize: 13
                                            font.bold: true
                                            color: model.type === "daily" ? root.colTertiary : root.colOutlineVariant
                                        }

                                        TapHandler {
                                            onTapped: root.toggleRecurring(model.rawIndex)
                                        }
                                        HoverHandler {
                                            id: habitHover
                                            cursorShape: Qt.PointingHandCursor
                                        }
                                    }

                                    // Task Title
                                    Text {
                                        Layout.fillWidth: true
                                        text: model.text
                                        font.pixelSize: 13
                                        font.strikeout: model.done
                                        color: model.done ? root.colOutline : (titleHover.hovered ? root.colPrimary : root.colText)
                                        elide: Text.ElideRight

                                        Behavior on color { ColorAnimation { duration: 180 } }

                                        TapHandler {
                                            onTapped: root.toggleTask(model.rawIndex)
                                        }
                                        HoverHandler {
                                            id: titleHover
                                            cursorShape: Qt.PointingHandCursor
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        visible: taskModel.count === 0
                        Layout.fillWidth: true
                        height: 32
                        color: "transparent"
                        Text {
                            anchors.centerIn: parent
                            text: root.activeFilter === "done" 
                                ? "No completed tasks yet" 
                                : (root.activeFilter === "active" ? "All done! ✦" : (root.activeFilter === "daily" ? "No daily habits added yet" : "No tasks added"))
                            font.pixelSize: 12
                            color: root.colOutline
                        }
                    }

                    // Task Input Field (Left recurring toggle + text input)
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 36
                        implicitHeight: 36
                        spacing: 8

                        // Daily recurring toggle (Left Side)
                        Rectangle {
                            id: dailyToggleBtn
                            Layout.preferredWidth: 36
                            Layout.preferredHeight: 36
                            implicitWidth: 36
                            implicitHeight: 36
                            radius: 10
                            color: root.nextTaskIsDaily ? root.colTertiary : (repHover.hovered ? root.colSurfaceHighest : root.colSurfaceHigh)
                            border.color: root.nextTaskIsDaily ? root.colTertiary : (repHover.hovered ? root.colOutline : root.colOutlineVariant)
                            border.width: 1
                            scale: repTap.pressed ? 0.93 : (repHover.hovered ? 1.05 : 1.0)

                            Behavior on color { ColorAnimation { duration: 180; easing.type: Easing.OutQuad } }
                            Behavior on border.color { ColorAnimation { duration: 180; easing.type: Easing.OutQuad } }
                            Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }

                            ToolTip.visible: repHover.hovered
                            ToolTip.text: (root.nextTaskIsDaily ? "Creating Daily Habit" : "Make Daily Habit") + " (Ctrl+R)"
                            ToolTip.delay: 250

                            Text {
                                anchors.centerIn: parent
                                text: "autorenew"
                                font.family: "Material Symbols Rounded"
                                font.pixelSize: 18
                                color: root.nextTaskIsDaily ? "#2a1526" : (repHover.hovered ? root.colText : root.colOutline)
                                rotation: root.nextTaskIsDaily ? 180 : 0
                                Behavior on rotation { NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
                            }

                            TapHandler {
                                id: repTap
                                onTapped: {
                                    root.nextTaskIsDaily = !root.nextTaskIsDaily
                                    inputField.forceActiveFocus()
                                }
                            }
                            HoverHandler {
                                id: repHover
                                cursorShape: Qt.PointingHandCursor
                            }
                        }


                        TextField {
                            id: inputField
                            enabled: root.todoLoaded
                            Layout.fillWidth: true
                            Layout.preferredHeight: 36
                            implicitHeight: 36
                            placeholderText: root.nextTaskIsDaily ? "Add daily habit... (Press Enter)" : "Add task... (Press Enter)"
                            placeholderTextColor: Qt.alpha(root.colTextVariant, 0.7)
                            color: root.colText
                            font.pixelSize: 12
                            verticalAlignment: TextInput.AlignVCenter

                            background: Rectangle {
                                color: root.colSurfaceHigh
                                radius: 10
                                border.color: inputField.activeFocus ? (root.nextTaskIsDaily ? root.colTertiary : root.colPrimary) : root.colOutlineVariant
                                border.width: 1
                            }
                            padding: 10

                            Keys.onPressed: function(event) {
                                if (event.key === Qt.Key_R && (event.modifiers & Qt.ControlModifier)) {
                                    root.nextTaskIsDaily = !root.nextTaskIsDaily
                                    event.accepted = true
                                }
                            }

                            onAccepted: {
                                if (text.trim().length > 0) {
                                    if (root.addTask(text.trim(), root.nextTaskIsDaily ? "daily" : "today")) text = ""
                                }
                            }
                        }
                    }
                }
            }

            // ------------------------------------------
            // Page 2: Agenda & Google Calendar
            // ------------------------------------------
            Item {
                id: agendaPage
                x: slidingContainer.width
                y: 0
                width: slidingContainer.width
                height: agendaViewCol.implicitHeight
                enabled: root.currentMainTab === "agenda"

                ColumnLayout {
                    id: agendaViewCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    spacing: 10

                    // Filter row: Today | Upcoming | All + Sync Button (Icons)
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Repeater {
                            model: [
                                { "key": "today", "icon": "today", "label": "Today's Events" },
                                { "key": "upcoming", "icon": "event_upcoming", "label": "Upcoming Events" },
                                { "key": "all", "icon": "calendar_month", "label": "All Events" }
                            ]
                            delegate: Rectangle {
                                Layout.fillWidth: true
                                height: 28
                                radius: 8
                                color: root.agendaFilter === modelData.key ? root.colTertiary : (calFilterHover.hovered ? root.colSurfaceHigh : "transparent")
                                border.color: root.agendaFilter === modelData.key ? root.colTertiary : "transparent"
                                border.width: 1

                                Behavior on color { ColorAnimation { duration: 120 } }
                                Behavior on border.color { ColorAnimation { duration: 120 } }

                                ToolTip.visible: calFilterHover.hovered
                                ToolTip.text: modelData.label
                                ToolTip.delay: 300

                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.icon
                                    font.family: "Material Symbols Rounded"
                                    font.pixelSize: 15
                                    color: root.agendaFilter === modelData.key ? "#2a1526" : (calFilterHover.hovered ? root.colText : root.colTextVariant)
                                }

                                TapHandler {
                                    onTapped: {
                                        root.agendaFilter = modelData.key
                                        root.syncAgendaModel()
                                    }
                                }

                                HoverHandler {
                                    id: calFilterHover
                                    cursorShape: Qt.PointingHandCursor
                                }
                            }
                        }

                        // Sync button
                        Rectangle {
                            id: syncBtn
                            Layout.preferredWidth: 28
                            Layout.preferredHeight: 28
                            radius: 8
                            color: syncTap.pressed ? root.colSurfaceHighest : (syncHover.hovered ? root.colSurfaceHighest : root.colSurfaceHigh)
                            border.color: root.colOutlineVariant
                            border.width: 1
                            scale: syncTap.pressed ? 0.93 : (syncHover.hovered ? 1.05 : 1.0)

                            Behavior on scale { NumberAnimation { duration: 120 } }

                            ToolTip.visible: syncHover.hovered
                            ToolTip.text: "Sync Calendar"
                            ToolTip.delay: 250

                            Text {
                                anchors.centerIn: parent
                                text: "sync"
                                font.family: "Material Symbols Rounded"
                                font.pixelSize: 16
                                color: root.colTertiary
                            }

                            TapHandler {
                                id: syncTap
                                onTapped: syncCalendarProc.running = true
                            }
                            HoverHandler {
                                id: syncHover
                                cursorShape: Qt.PointingHandCursor
                            }
                        }


                        // Connect Google Calendar Button
                        Rectangle {
                            id: connectCalBtn
                            Layout.preferredWidth: 28
                            Layout.preferredHeight: 28
                            radius: 8
                            color: root.calendarSettingsOpen ? root.colTertiary : (connHover.hovered ? root.colSurfaceHighest : root.colSurfaceHigh)
                            border.color: root.calendarSettingsOpen ? root.colTertiary : (root.savedIcalUrl.length > 0 ? root.colSuccess : root.colOutlineVariant)
                            border.width: 1
                            scale: connTap.pressed ? 0.93 : (connHover.hovered ? 1.05 : 1.0)

                            Behavior on color { ColorAnimation { duration: 150 } }
                            Behavior on border.color { ColorAnimation { duration: 150 } }
                            Behavior on scale { NumberAnimation { duration: 120 } }

                            ToolTip.visible: connHover.hovered
                            ToolTip.text: root.calendarSettingsOpen ? "Close Calendar Settings" : (root.savedIcalUrl.length > 0 ? "Google Calendar Connected (Click to edit)" : "Connect Google Calendar")
                            ToolTip.delay: 250

                            Text {
                                anchors.centerIn: parent
                                text: root.savedIcalUrl.length > 0 ? "cloud_done" : "cloud_sync"
                                font.family: "Material Symbols Rounded"
                                font.pixelSize: 16
                                color: root.calendarSettingsOpen ? "#2a1526" : (root.savedIcalUrl.length > 0 ? root.colSuccess : root.colTertiary)
                            }

                            TapHandler {
                                id: connTap
                                onTapped: {
                                    root.calendarSettingsOpen = !root.calendarSettingsOpen
                                    if (root.calendarSettingsOpen) {
                                        icalUrlInput.text = root.savedIcalUrl
                                    }
                                }
                            }
                            HoverHandler {
                                id: connHover
                                cursorShape: Qt.PointingHandCursor
                            }
                        }

                    }

                    // Expandable Google Calendar Connect Drawer
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: root.calendarSettingsOpen ? (calSettingsCol.implicitHeight + 16) : 0
                        visible: Layout.preferredHeight > 0
                        opacity: root.calendarSettingsOpen ? 1.0 : 0.0
                        radius: 12
                        color: root.colSurfaceLow
                        border.color: root.savedIcalUrl.length > 0 ? root.colSuccess : root.colTertiary
                        border.width: 1
                        clip: true

                        Behavior on Layout.preferredHeight {
                            NumberAnimation {
                                duration: 320
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: [0.05, 0.7, 0.1, 1.0, 1.0, 1.0]
                            }
                        }
                        Behavior on opacity {
                            NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
                        }

                        ColumnLayout {
                            id: calSettingsCol
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            anchors.bottomMargin: 10
                            anchors.topMargin: root.calendarSettingsOpen ? 10 : -16
                            spacing: 8

                            Behavior on anchors.topMargin {
                                NumberAnimation {
                                    duration: 320
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: [0.05, 0.7, 0.1, 1.0, 1.0, 1.0]
                                }
                            }

                            // Header row
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                Text {
                                    text: "calendar_month"
                                    font.family: "Material Symbols Rounded"
                                    font.pixelSize: 15
                                    color: root.colTertiary
                                }

                                Text {
                                    text: "Google Calendar Sync"
                                    font.pixelSize: 11
                                    font.bold: true
                                    color: root.colText
                                }

                                Item { Layout.fillWidth: true }

                                Rectangle {
                                    radius: 6
                                    color: root.savedIcalUrl.length > 0 ? Qt.alpha(root.colSuccess, 0.2) : Qt.alpha(root.colOutline, 0.2)
                                    implicitWidth: statusText.implicitWidth + 10
                                    implicitHeight: 18

                                    Text {
                                        id: statusText
                                        anchors.centerIn: parent
                                        text: root.savedIcalUrl.length > 0 ? "Connected" : "Not Linked"
                                        font.pixelSize: 9
                                        font.bold: true
                                        color: root.savedIcalUrl.length > 0 ? root.colSuccess : root.colTextVariant
                                    }
                                }
                            }

                            // Instructions
                            Text {
                                Layout.fillWidth: true
                                text: "Paste Secret iCal URL (Google Calendar → Settings → Integrate calendar → Secret address in iCal format):"
                                font.pixelSize: 9
                                color: root.colTextVariant
                                wrapMode: Text.Wrap
                            }

                            // URL input field
                            TextField {
                                id: icalUrlInput
                                Layout.fillWidth: true
                                Layout.preferredHeight: 32
                                implicitHeight: 32
                                placeholderText: "https://calendar.google.com/calendar/ical/.../basic.ics"
                                placeholderTextColor: Qt.alpha(root.colTextVariant, 0.6)
                                color: root.colText
                                font.pixelSize: 11
                                verticalAlignment: TextInput.AlignVCenter
                                text: root.savedIcalUrl

                                background: Rectangle {
                                    color: root.colSurfaceHigh
                                    radius: 8
                                    border.color: icalUrlInput.activeFocus ? root.colTertiary : root.colOutlineVariant
                                    border.width: 1
                                }
                                padding: 6

                                onAccepted: saveActionBtn.save()
                            }

                            // Action buttons
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                Rectangle {
                                    id: saveActionBtn
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 28
                                    implicitHeight: 28
                                    radius: 8
                                    color: root.colPrimary
                                    scale: saveActTap.pressed ? 0.95 : (saveActHover.hovered ? 1.02 : 1.0)
                                    Behavior on scale { NumberAnimation { duration: 120 } }

                                    function save() {
                                        if (icalUrlInput.text.trim().length > 0) {
                                            saveCalendarConfigProc.icsUrl = icalUrlInput.text.trim()
                                            saveCalendarConfigProc.running = true
                                            root.calendarSettingsOpen = false
                                        }
                                    }

                                    Text {
                                        anchors.centerIn: parent
                                        text: "Connect & Sync"
                                        font.pixelSize: 11
                                        font.bold: true
                                        color: root.colTextOnPrimary
                                    }

                                    TapHandler {
                                        id: saveActTap
                                        onTapped: saveActionBtn.save()
                                    }
                                    HoverHandler {
                                        id: saveActHover
                                        cursorShape: Qt.PointingHandCursor
                                    }
                                }

                                // Remove / Disconnect button
                                Rectangle {
                                    visible: root.savedIcalUrl.length > 0
                                    Layout.preferredWidth: 28
                                    Layout.preferredHeight: 28
                                    implicitHeight: 28
                                    radius: 8
                                    color: root.colSurfaceHigh
                                    border.color: discHover.hovered ? root.colError : root.colOutlineVariant
                                    border.width: 1

                                    ToolTip.visible: discHover.hovered
                                    ToolTip.text: "Disconnect Calendar"
                                    ToolTip.delay: 200

                                    Text {
                                        anchors.centerIn: parent
                                        text: "delete"
                                        font.family: "Material Symbols Rounded"
                                        font.pixelSize: 15
                                        color: discHover.hovered ? root.colError : root.colTextVariant
                                    }

                                    TapHandler {
                                        id: discTap
                                        onTapped: {
                                            saveCalendarConfigProc.icsUrl = ""
                                            saveCalendarConfigProc.running = true
                                            icalUrlInput.text = ""
                                            root.calendarSettingsOpen = false
                                        }
                                    }
                                    HoverHandler {
                                        id: discHover
                                        cursorShape: Qt.PointingHandCursor
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: 1
                        color: root.colOutlineVariant
                    }

                    // Agenda Events List
                    ListView {
                        id: agendaListView
                        Layout.fillWidth: true
                        implicitHeight: contentHeight
                        clip: false
                        add: Transition {
                            ParallelAnimation {
                                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 350; easing.type: Easing.OutExpo }
                                NumberAnimation { property: "x"; from: -20; to: 0; duration: 350; easing.type: Easing.OutExpo }
                            }
                        }
                        remove: Transition {
                            ParallelAnimation {
                                NumberAnimation { property: "opacity"; to: 0; duration: 250; easing.type: Easing.InCubic }
                                NumberAnimation { property: "scale"; to: 0.8; duration: 250; easing.type: Easing.InCubic }
                            }
                        }
                        displaced: Transition {
                            NumberAnimation { properties: "x,y"; duration: 300; easing.type: Easing.OutExpo }
                        }

                        spacing: 6
                        interactive: false
                        model: agendaModel

                        delegate: Item {
                            id: eventItemWrapper
                            width: agendaListView.width
                            height: 48
                            clip: true

                            // Underneath: Red Slide-to-Delete reveal for local events
                            Rectangle {
                                anchors.fill: parent
                                radius: 10
                                color: root.colError
                                visible: model.source === "local"
                                opacity: Math.min(1.0, Math.abs(eventCard.x) / 60)

                                RowLayout {
                                    anchors.right: parent.right
                                    anchors.rightMargin: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 6

                                    Text {
                                        text: "delete"
                                        font.family: "Material Symbols Rounded"
                                        font.pixelSize: 18
                                        color: "#2a1526"
                                    }
                                    Text {
                                        text: eventCard.x < -80 ? "Release to delete" : "Slide to delete"
                                        font.pixelSize: 11
                                        font.bold: true
                                        color: "#2a1526"
                                    }
                                }
                            }

                            // Top: Event Card
                            Rectangle {
                                id: eventCard
                                width: parent.width
                                height: parent.height
                                radius: 10
                                color: root.selectedIndex === index ? root.colSurfaceHighest : (eventHover.hovered ? root.colSurfaceHighest : root.colSurfaceHigh)
                                border.color: root.selectedIndex === index ? root.colTertiary : (model.isToday ? root.colTertiary : root.colOutlineVariant)
                                border.width: root.selectedIndex === index ? 2 : 1
                                scale: root.selectedIndex === index ? 1.012 : (eventHover.hovered ? 1.008 : 1.0)

                                Behavior on color { ColorAnimation { duration: 180; easing.type: Easing.OutQuad } }
                                Behavior on border.color { ColorAnimation { duration: 180; easing.type: Easing.OutQuad } }
                                Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutQuad } }

                                TapHandler {
                                    onTapped: root.selectedIndex = index
                                }

                                DragHandler {
                                    id: eventDragHandler
                                    enabled: model.source === "local"
                                    target: eventCard
                                    xAxis.maximum: 0
                                    xAxis.minimum: -eventItemWrapper.width
                                    yAxis.enabled: false

                                    onActiveChanged: {
                                        if (!active) {
                                            if (eventCard.x < -80) {
                                                deleteEventAnim.start()
                                            } else {
                                                snapEventAnim.start()
                                            }
                                        }
                                    }
                                }

                                NumberAnimation {
                                    id: snapEventAnim
                                    target: eventCard
                                    property: "x"
                                    to: 0
                                    duration: 320
                                    easing.type: Easing.OutBack
                                    easing.overshoot: 1.1
                                }

                                SequentialAnimation {
                                    id: deleteEventAnim
                                    ParallelAnimation {
                                        NumberAnimation { target: eventCard; property: "x"; to: -eventItemWrapper.width; duration: 220; easing.type: Easing.InQuad }
                                        NumberAnimation { target: eventCard; property: "opacity"; to: 0; duration: 200 }
                                    }
                                    ScriptAction {
                                        script: {
                                            deleteLocalEventProc.eventId = model.eventId
                                            deleteLocalEventProc.running = true
                                        }
                                    }
                                }

                                HoverHandler { id: eventHover }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 12
                                    spacing: 10

                                    // Time pill
                                    Rectangle {
                                        Layout.preferredWidth: 68
                                        Layout.preferredHeight: 28
                                        radius: 7
                                        color: model.isToday ? "#382334" : root.colSurfaceLow

                                        Text {
                                            anchors.centerIn: parent
                                            text: model.time
                                            font.pixelSize: 10
                                            font.bold: true
                                            color: model.isToday ? root.colTertiary : root.colTextVariant
                                        }
                                    }

                                    // Event Details
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 2

                                        Text {
                                            Layout.fillWidth: true
                                            text: model.title
                                            font.pixelSize: 12
                                            font.bold: true
                                            color: root.colText
                                            elide: Text.ElideRight
                                        }

                                        RowLayout {
                                            spacing: 4
                                            Text {
                                                text: model.dateDisplay
                                                font.pixelSize: 10
                                                color: root.colOutline
                                            }
                                            Text {
                                                visible: model.location.length > 0
                                                text: "· " + model.location
                                                font.pixelSize: 10
                                                color: root.colPrimary
                                                elide: Text.ElideRight
                                            }
                                            Text {
                                                visible: model.reminders !== undefined && model.reminders.length > 0
                                                text: "· 🔔 " + model.reminders
                                                font.pixelSize: 10
                                                color: root.colTertiary
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Empty State for Agenda
                    Rectangle {
                        visible: agendaModel.count === 0
                        Layout.fillWidth: true
                        height: root.savedIcalUrl.length === 0 ? 56 : 40
                        color: "transparent"

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 4
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: "No events scheduled"
                                font.pixelSize: 12
                                color: root.colOutline
                            }
                            Text {
                                visible: root.savedIcalUrl.length > 0
                                Layout.alignment: Qt.AlignHCenter
                                text: "Add an event below"
                                font.pixelSize: 10
                                color: root.colTextVariant
                            }
                            Rectangle {
                                visible: root.savedIcalUrl.length === 0 && !root.calendarSettingsOpen
                                Layout.alignment: Qt.AlignHCenter
                                implicitWidth: emptyConnText.implicitWidth + 16
                                implicitHeight: 22
                                radius: 6
                                color: emptyConnHover.hovered ? root.colSurfaceHighest : root.colSurfaceHigh
                                border.color: root.colTertiary
                                border.width: 1

                                Text {
                                    id: emptyConnText
                                    anchors.centerIn: parent
                                    text: "＋ Connect Google Calendar"
                                    font.pixelSize: 10
                                    font.bold: true
                                    color: root.colTertiary
                                }

                                TapHandler {
                                    onTapped: {
                                        root.calendarSettingsOpen = true
                                        icalUrlInput.forceActiveFocus()
                                    }
                                }
                                HoverHandler {
                                    id: emptyConnHover
                                    cursorShape: Qt.PointingHandCursor
                                }
                            }
                        }
                    }

                    // Quick Add Event Field (Press Enter to Add!)
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        enabled: !addLocalEventProc.running

                        RowLayout {
                            id: eventAddRow
                            Layout.fillWidth: true
                            Layout.preferredHeight: 36
                            spacing: 8

                            function triggerAddEvent() {
                                if (addLocalEventProc.running || eventTitleInput.text.trim().length === 0)
                                    return
                                root.eventAddError = ""
                                addLocalEventProc.eventTitle = eventTitleInput.text.trim()
                                addLocalEventProc.eventDate = root.selectedEventDate || root.getTodayString()
                                addLocalEventProc.eventTime = root.selectedEventTime || "All Day"
                                addLocalEventProc.running = true
                            }

                            function completeAddEvent(exitCode) {
                                if (exitCode !== 0) {
                                    root.eventAddError = "Could not save event. Your draft was kept; check calendar state and retry."
                                    return
                                }
                                root.eventAddError = ""
                                eventTitleInput.text = ""
                                root.selectedEventDate = root.getTodayString()
                                root.selectedEventDateLabel = "Today"
                                root.selectedEventTime = "All Day"
                                root.dateTimeSelectorOpen = false
                                syncCalendarProc.running = true
                            }

                            TextField {
                                id: eventTitleInput
                                Layout.fillWidth: true
                                Layout.preferredHeight: 36
                                placeholderText: "Event title... (Press Enter)"
                                placeholderTextColor: Qt.alpha(root.colTextVariant, 0.7)
                                color: root.colText
                                font.pixelSize: 12
                                verticalAlignment: TextInput.AlignVCenter

                                background: Rectangle {
                                    color: root.colSurfaceHigh
                                    radius: 10
                                    border.color: eventTitleInput.activeFocus ? root.colTertiary : root.colOutlineVariant
                                    border.width: 1
                                }
                                padding: 10

                                onAccepted: parent.triggerAddEvent()
                            }

                            // Date & Time Selector Trigger Button
                            Rectangle {
                                Layout.preferredWidth: 120
                                Layout.preferredHeight: 36
                                radius: 10
                                color: root.dateTimeSelectorOpen ? root.colSurfaceHighest : root.colSurfaceHigh
                                border.color: root.dateTimeSelectorOpen ? root.colTertiary : root.colOutlineVariant
                                border.width: 1

                                Behavior on color { ColorAnimation { duration: 120 } }
                                Behavior on border.color { ColorAnimation { duration: 120 } }

                                RowLayout {
                                    anchors.centerIn: parent
                                    spacing: 4

                                    Text {
                                        text: "event"
                                        font.family: "Material Symbols Rounded"
                                        font.pixelSize: 15
                                        color: root.dateTimeSelectorOpen ? root.colTertiary : root.colTextVariant
                                    }

                                    Text {
                                        text: root.selectedEventDateLabel + " · " + (root.selectedEventTime === "All Day" ? "All Day" : root.selectedEventTime.replace(":00", ""))
                                        font.pixelSize: 10
                                        font.bold: true
                                        color: root.dateTimeSelectorOpen ? root.colTertiary : root.colText
                                        elide: Text.ElideRight
                                    }
                                }

                                TapHandler {
                                    onTapped: root.dateTimeSelectorOpen = !root.dateTimeSelectorOpen
                                }
                                HoverHandler {
                                    cursorShape: Qt.PointingHandCursor
                                }
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            visible: addLocalEventProc.running || root.eventAddError.length > 0
                            text: addLocalEventProc.running ? "Saving event…" : root.eventAddError
                            font.pixelSize: 11
                            color: root.eventAddError.length > 0 ? root.colError : root.colTextVariant
                            wrapMode: Text.WordWrap
                        }

                        // Expandable Date & Time selector drawer
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: root.dateTimeSelectorOpen ? (dtSelectorCol.implicitHeight + 16) : 0
                            visible: Layout.preferredHeight > 0
                            opacity: root.dateTimeSelectorOpen ? 1.0 : 0.0
                            radius: 12
                            color: root.colSurfaceLow
                            border.color: root.colOutlineVariant
                            border.width: 1
                            clip: true

                            Behavior on Layout.preferredHeight {
                                NumberAnimation {
                                    duration: 320
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: [0.05, 0.7, 0.1, 1.0, 1.0, 1.0]
                                }
                            }
                            Behavior on opacity {
                                NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
                            }

                            ColumnLayout {
                                id: dtSelectorCol
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.leftMargin: 8
                                anchors.rightMargin: 8
                                anchors.bottomMargin: 8
                                anchors.topMargin: root.dateTimeSelectorOpen ? 8 : -16
                                spacing: 8

                                Behavior on anchors.topMargin {
                                    NumberAnimation {
                                        duration: 320
                                        easing.type: Easing.BezierSpline
                                        easing.bezierCurve: [0.05, 0.7, 0.1, 1.0, 1.0, 1.0]
                                    }
                                }

                                // --- Date Header ---
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 6
                                    Text {
                                        text: "calendar_today"
                                        font.family: "Material Symbols Rounded"
                                        font.pixelSize: 13
                                        color: root.colTertiary
                                    }
                                    Text {
                                        text: "Date:"
                                        font.pixelSize: 11
                                        font.bold: true
                                        color: root.colTextVariant
                                    }
                                    Text {
                                        text: root.selectedEventDateLabel
                                        font.pixelSize: 11
                                        color: root.colTertiary
                                        font.bold: true
                                    }
                                }

                                // Date Chips: 8 upcoming days
                                GridLayout {
                                    Layout.fillWidth: true
                                    columns: 4
                                    columnSpacing: 5
                                    rowSpacing: 5

                                    Repeater {
                                        model: root.getUpcomingDays()
                                        delegate: Rectangle {
                                            Layout.fillWidth: true
                                            Layout.preferredHeight: 26
                                            radius: 7
                                            color: root.selectedEventDate === modelData.iso ? root.colTertiary : (dateChipHover.hovered ? root.colSurfaceHighest : root.colSurfaceHigh)
                                            border.color: root.selectedEventDate === modelData.iso ? root.colTertiary : (dateChipHover.hovered ? root.colTextVariant : root.colOutlineVariant)
                                            border.width: 1
                                            scale: dateChipHover.hovered ? 1.05 : 1.0

                                            Behavior on color { ColorAnimation { duration: 150; easing.type: Easing.OutQuad } }
                                            Behavior on border.color { ColorAnimation { duration: 150; easing.type: Easing.OutQuad } }
                                            Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }

                                            Text {
                                                anchors.centerIn: parent
                                                text: modelData.label
                                                font.pixelSize: 10
                                                color: root.selectedEventDate === modelData.iso ? "#2a1526" : root.colText
                                                font.bold: root.selectedEventDate === modelData.iso
                                            }

                                            TapHandler {
                                                onTapped: {
                                                    root.selectedEventDate = modelData.iso
                                                    root.selectedEventDateLabel = modelData.label
                                                }
                                            }
                                            HoverHandler {
                                                id: dateChipHover
                                                cursorShape: Qt.PointingHandCursor
                                            }
                                        }
                                    }
                                }

                                Rectangle {
                                    Layout.fillWidth: true
                                    height: 1
                                    color: root.colOutlineVariant
                                }

                                // --- Time Header ---
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 6
                                    Text {
                                        text: "schedule"
                                        font.family: "Material Symbols Rounded"
                                        font.pixelSize: 13
                                        color: root.colTertiary
                                    }
                                    Text {
                                        text: "Time:"
                                        font.pixelSize: 11
                                        font.bold: true
                                        color: root.colTextVariant
                                    }
                                    Text {
                                        text: root.selectedEventTime
                                        font.pixelSize: 11
                                        color: root.colTertiary
                                        font.bold: true
                                    }
                                }

                                // Time Chips
                                GridLayout {
                                    Layout.fillWidth: true
                                    columns: 3
                                    columnSpacing: 5
                                    rowSpacing: 5

                                    Repeater {
                                        model: ["All Day", "09:00 AM", "12:00 PM", "03:00 PM", "06:00 PM", "08:00 PM"]
                                        delegate: Rectangle {
                                            Layout.fillWidth: true
                                            Layout.preferredHeight: 26
                                            radius: 7
                                            color: root.selectedEventTime === modelData ? root.colTertiary : (timeChipHover.hovered ? root.colSurfaceHighest : root.colSurfaceHigh)
                                            border.color: root.selectedEventTime === modelData ? root.colTertiary : (timeChipHover.hovered ? root.colTextVariant : root.colOutlineVariant)
                                            border.width: 1
                                            scale: timeChipHover.hovered ? 1.05 : 1.0

                                            Behavior on color { ColorAnimation { duration: 150; easing.type: Easing.OutQuad } }
                                            Behavior on border.color { ColorAnimation { duration: 150; easing.type: Easing.OutQuad } }
                                            Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }

                                            Text {
                                                anchors.centerIn: parent
                                                text: modelData
                                                font.pixelSize: 10
                                                color: root.selectedEventTime === modelData ? "#2a1526" : root.colText
                                                font.bold: root.selectedEventTime === modelData
                                            }

                                            TapHandler {
                                                onTapped: {
                                                    root.selectedEventTime = modelData
                                                }
                                            }
                                            HoverHandler {
                                                id: timeChipHover
                                                cursorShape: Qt.PointingHandCursor
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
}
}
