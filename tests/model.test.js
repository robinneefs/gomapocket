// Run: node --test tests/model.test.js
const test = require("node:test")
const assert = require("node:assert")
const model = require("../Model.js")

const toplevel = (address, focusHistoryID, extra = {}) => ({
  workspace: { name: "special:minimized" },
  lastIpcObject: { address, focusHistoryID, class: "app", title: "t", tags: ["omarchy-minimized-from-3"], ...extra }
})

test("lists only pocketed windows, newest first, with their origin", () => {
  const open = { workspace: { name: "1" }, lastIpcObject: { address: "0x1" } }
  const list = model.parkedWindows([toplevel("0xa", 5), open, toplevel("0xb", 2)])
  assert.deepStrictEqual(list.map(w => w.address), ["0xb", "0xa"])
  assert.strictEqual(list[0].origin, "3")
})

test("rejects anything that is not a window address", () => {
  assert.strictEqual(model.parkedWindows([toplevel("0x1; rm -rf ~", 1)]).length, 0)
  assert.strictEqual(model.isAddress("$(id)"), false)
})

test("bounds long titles and ignores markup-shaped tags", () => {
  const [w] = model.parkedWindows([toplevel("0xa", 1, { title: "x".repeat(5000), tags: ["omarchy-minimized-from-<b>"] })])
  assert.ok(w.title.length <= 121)
  assert.strictEqual(w.origin, "")
})

test("knows which windows are playing sound, by their process", () => {
  const pids = model.audiblePids("24896 2267 2248\n")
  assert.strictEqual(model.isAudible({ pid: 2267 }, pids), true)
  assert.strictEqual(model.isAudible({ pid: 99 }, pids), false)
  assert.strictEqual(model.isAudible({ pid: 0 }, pids), false)
  assert.strictEqual(model.isAudible({ pid: 2267 }, model.audiblePids("")), false)
  // Nothing but numbers is taken in.
  assert.strictEqual(model.isAudible({ pid: 1 }, model.audiblePids("1; rm -rf ~ x")), false)
})

test("a pocketed window carries its process id", () => {
  const list = model.parkedWindows([toplevel("0xa", 1, { pid: 2267 })])
  assert.strictEqual(list[0].pid, 2267)
})

test("keeps the window's handle, for its preview", () => {
  const handle = { title: "t" }
  assert.strictEqual(model.parkedWindows([toplevel("0xa", 1, {}), { ...toplevel("0xb", 2), wayland: handle }])
    .find(w => w.address === "0xb").toplevel, handle)
  assert.strictEqual(model.parkedWindows([toplevel("0xa", 1)])[0].toplevel, null)
})
