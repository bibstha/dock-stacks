// Run: node tests/fan-model.test.js
const assert = require("node:assert/strict")
const m = require("../FanModel.js")

// Layout
const base = m.fanPoint(0, 68, 4200)
assert.equal(base.x, 0); assert.equal(base.angle, 0)
const top = m.fanPoint(11, 68, 4200)
assert.ok(top.x > 0 && top.x < 100, "the fan curves right, gently")
assert.ok(top.angle > 5 && top.angle < 15, "and tilts a little")
assert.ok(m.fanPoint(5, 68, 4200).x < top.x, "the curve grows as it rises")
assert.equal(m.fanCapacity(1300, 68, 16, 50, 12), 12)
assert.equal(m.fanCapacity(300, 68, 16, 50, 12), 3)
assert.equal(m.fanCapacity(10, 68, 16, 50, 12), 1)
assert.equal(m.gridColumns(1), 3)
assert.equal(m.gridColumns(10), 4)
assert.equal(m.gridColumns(500), 5)
assert.equal(m.gridIconSize(undefined), 48)
assert.equal(m.gridIconSize(13), 32)
assert.equal(m.gridIconSize(61), 64)
assert.equal(m.gridIconSize(400), 96)

// Views and settings
assert.equal(m.effectiveView("auto", 5, 12), "fan")
assert.equal(m.effectiveView("auto", 13, 12), "grid")
assert.equal(m.effectiveView("list", 100, 12), "list")
assert.deepEqual(m.normalizeSettings(undefined), { sort: "added", view: "auto" })
assert.deepEqual(m.normalizeSettings({ sort: "kind", view: "bogus" }), { sort: "kind", view: "auto" })

// Listing: stat --printf '%Z\t%W\t%Y\t%F\t%n\0'
const raw = [
  "300\t0\t100\tregular file\tb.png",
  "200\t150\t400\tdirectory\tA folder",
  "100\t90\t500\tregular file\tweird\tname.pdf",
  "bad record",
  ""
].join("\0")
const items = m.parseStat(raw, "/data/x/")
assert.equal(items.length, 3)
assert.deepEqual(items[0], { name: "b.png", path: "/data/x/b.png", isDir: false, added: 300, created: 100, modified: 100 })
assert.equal(items[1].isDir, true)
assert.equal(items[2].name, "weird\tname.pdf")

const names = (sort) => m.sortEntries(items, sort).map((e) => e.name)
assert.deepEqual(names("added"), ["b.png", "A folder", "weird\tname.pdf"])
assert.deepEqual(names("modified"), ["weird\tname.pdf", "A folder", "b.png"])
assert.deepEqual(names("created"), ["A folder", "b.png", "weird\tname.pdf"])
assert.deepEqual(names("name"), ["A folder", "b.png", "weird\tname.pdf"])
assert.deepEqual(names("kind"), ["A folder", "weird\tname.pdf", "b.png"])
assert.deepEqual(m.sortEntries([{ name: "f10", added: 1 }, { name: "f9", added: 1 }], "name").map((e) => e.name), ["f9", "f10"])

// Icons and URLs
assert.equal(m.iconName("Report.PDF", false), "application-pdf")
assert.equal(m.iconName("photo.HEIC", false), "image-x-generic")
assert.equal(m.iconName("notes", false), "text-x-generic")
assert.equal(m.iconName(".bashrc", false), "text-x-generic")
assert.equal(m.iconName("anything.zip", true), "folder")
assert.ok(m.isImage("a.png") && !m.isImage("a.pdf"))
assert.equal(m.fileUrl("/tmp/a b/#1?.png"), "file:///tmp/a%20b/%231%3F.png")
console.log("ok")
