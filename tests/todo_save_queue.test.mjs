import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";
import vm from "node:vm";

const qml = readFileSync(new URL("../TodoWidget.qml", import.meta.url), "utf8");
function handler(name) {
    const match = qml.match(new RegExp("^ {4}function " + name + "\\([^\\n]*\\) \\{[\\s\\S]*?^ {4}\\}", "m"));
    assert.ok(match, "missing actual QML handler " + name);
    return match[0];
}
function fixture(loaded = true) {
    let running = false;
    const snapshots = [];
    const callbacks = [];
    const writeProc = {content: "", get running(){return running;}, set running(v){if(v && !running) snapshots.push(this.content); running=v;}};
    const readProc = {running:false, output:""};
    const root = {todoLoaded:loaded, todoWriteInFlight:false, todoQueuedPayload:"", todoError:"", masterList:[], getTodayString:()=>"2026-12-26",syncTaskModel:()=>{}};
    const c = {root,writeProc,readProc,getTodayString:root.getTodayString,Qt:{callLater:fn=>callbacks.push(fn)},console:{log:()=>{}},syncTaskModel:()=>{}};
    Object.defineProperty(c, "masterList", {get:()=>root.masterList,set:v=>{root.masterList=v;}});
    vm.createContext(c);
    const functions = ["beginTodoRead","completeTodoRead","saveTodos","flushTodoSave","completeTodoSave","addTask","toggleTask","deleteTask","checkDayRollover"];
    vm.runInContext(functions.map(handler).join("\n"), c);
    for(const name of functions) root[name]=c[name];
    c.finish = code => { running=false;c.completeTodoSave(code);while(callbacks.length)callbacks.shift()(); };
    c.snapshots=snapshots;
    return c;
}

test("rapid add/edit/delete queues only the latest complete snapshot",()=>{
    const f=fixture();
    f.addTask("first","today");
    f.addTask("second","daily");
    f.toggleTask(1);
    f.deleteTask(0);
    assert.equal(f.snapshots.length,1);
    assert.equal(JSON.parse(f.writeProc.content).tasks[0].text,"first");
    f.finish(0);
    assert.equal(f.snapshots.length,2);
    assert.equal(JSON.parse(f.snapshots[1]).tasks[0].text,"second");
    assert.equal(JSON.parse(f.snapshots[1]).tasks[0].done,true);
    f.finish(0);
    assert.equal(f.root.todoQueuedPayload,"");
    assert.equal(f.root.todoWriteInFlight,false);
});
test("failed write retains newest unsaved snapshot and allows retry",()=>{
    const f=fixture();f.addTask("first","today");f.addTask("newest","today");f.finish(1);
    assert.match(f.root.todoError,/not saved/);
    assert.equal(JSON.parse(f.root.todoQueuedPayload).tasks.length,2);
    assert.equal(f.snapshots.length,1);
    f.flushTodoSave();assert.equal(JSON.parse(f.snapshots[1]).tasks[1].text,"newest");f.finish(0);
    assert.equal(f.root.todoError,"");
});
test("sole failed write is retained for retry",()=>{
    const f=fixture();f.addTask("first","daily");f.finish(1);
    assert.equal(JSON.parse(f.root.todoQueuedPayload).tasks[0].text,"first");
    f.flushTodoSave();f.finish(0);assert.equal(f.root.todoQueuedPayload,"");
});
test("failed startup read blocks mutations until successful retry",()=>{
    const f=fixture(false);f.beginTodoRead();f.readProc.running=false;f.completeTodoRead(1);
    assert.equal(f.addTask("not yet","today"),false);f.checkDayRollover();
    assert.equal(f.snapshots.length,0);assert.match(f.root.todoError,/Could not read/);
    f.beginTodoRead();f.readProc.output=JSON.stringify({lastResetDate:"2026-12-26",tasks:[{text:"existing",done:false,type:"today"}]});
    f.readProc.running=false;f.completeTodoRead(0);
    assert.equal(f.root.todoLoaded,true);assert.equal(f.masterList[0].text,"existing");
    assert.equal(f.addTask("now","daily"),true);
    assert.deepEqual(JSON.parse(f.snapshots[0]).tasks.map(t=>t.text),["existing","now"]);
});
test("native binding uses helper, routes exit and exposes retry",()=>{
    assert.match(qml,/command: root\.todoCommand\(\["--save-json", content\]\)/);
    assert.match(qml,/onExited: \(exitCode, exitStatus\) => \{ root\.completeTodoSave\(exitCode\) \}/);
    assert.match(qml,/text: root\.todoLoaded \? "Retry save" : "Retry load"/);
    assert.match(qml,/id: inputField\s+enabled: root\.todoLoaded/);
});
