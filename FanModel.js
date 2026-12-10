// Pure helpers for Stacks: listing, sorting, layout and file-type icons. No
// QML imports, so they run under plain node (tests/fan-model.test.js).

var SORTS = ["name", "added", "modified", "created", "kind"]
var VIEWS = ["fan", "grid", "list", "auto"]
var DEFAULTS = { sort: "added", view: "auto" }

// Items sit on a large circle that curves right as it rises, the way a Mac
// dock fan does. Returns the offset of item `index` (0 = nearest the dock)
// from the fan's base and the circle's slope there in degrees.
function fanPoint(index, step, radius) {
  var rise = index * step
  var r = Math.max(radius, rise + 1)
  var dx = r - Math.sqrt(r * r - rise * rise)
  var angle = Math.asin(rise / r) * 180 / Math.PI
  return { x: dx, y: -rise, angle: angle }
}

// How many items fit between the base and the top of the screen, keeping room
// for the "Open in Files" button.
function fanCapacity(baseY, step, topMargin, headerRoom, limit) {
  var room = baseY - topMargin - headerRoom
  var n = Math.floor(room / step)
  return Math.max(1, Math.min(limit, n))
}

// Automatic shows a fan when everything fits in one, else a grid.
function effectiveView(view, count, capacity) {
  if (view === "fan" || view === "grid" || view === "list") return view
  return count <= capacity ? "fan" : "grid"
}

// Grid size, kept compact (see NOTES.md): roughly square up to 5 columns,
// and at most 4 rows on screen before the grid scrolls.
var GRID_MAX_COLUMNS = 5
var GRID_MAX_ROWS = 4
var LIST_MAX_ROWS = 12
var GRID_ICON = { min: 32, max: 96, step: 8, fallback: 56 }

function gridColumns(count) {
  return Math.max(3, Math.min(GRID_MAX_COLUMNS, Math.ceil(Math.sqrt(Math.max(1, count)))))
}

function gridIconSize(value) {
  var n = Math.round(Number(value) / GRID_ICON.step) * GRID_ICON.step
  if (!isFinite(n) || n <= 0) return GRID_ICON.fallback
  return Math.max(GRID_ICON.min, Math.min(GRID_ICON.max, n))
}

function normalizeSettings(value) {
  var v = value && typeof value === "object" ? value : {}
  return {
    sort: SORTS.indexOf(v.sort) >= 0 ? v.sort : DEFAULTS.sort,
    view: VIEWS.indexOf(v.view) >= 0 ? v.view : DEFAULTS.view
  }
}

// Parses `stat --printf '%Z\t%W\t%Y\t%F\t%n\0'` run inside `dir`: change time
// (when the file landed in this folder, our "Date Added"), birth time (0 when
// the filesystem doesn't know it), modification time, type, name.
function parseStat(text, dir) {
  var out = []
  var records = String(text || "").split("\u0000")
  for (var i = 0; i < records.length; i++) {
    var rec = records[i]
    if (!rec) continue
    var parts = rec.split("\t")
    if (parts.length < 5) continue
    var name = parts.slice(4).join("\t")
    if (!name || name === "." || name === ".." || name.indexOf("/") >= 0) continue
    var modified = Number(parts[2]) || 0
    var born = Number(parts[1]) || 0
    out.push({
      name: name,
      path: dir.replace(/\/+$/, "") + "/" + name,
      isDir: parts[3] === "directory",
      added: Number(parts[0]) || modified,
      created: born > 0 ? born : modified,
      modified: modified
    })
  }
  return out
}

function compareNames(a, b) {
  var x = a.name.toLowerCase(), y = b.name.toLowerCase()
  if (typeof x.localeCompare === "function") {
    var c = x.localeCompare(y, undefined, { numeric: true, sensitivity: "base" })
    if (c !== 0) return c
  }
  return x < y ? -1 : x > y ? 1 : 0
}

function kindKey(entry) {
  return entry.isDir ? "" : (extension(entry.name) || "~")
}

// Sorted copy. Dates are newest first, as on a Mac; the first item is the one
// nearest the dock in a fan and the first one in a grid or list.
function sortEntries(list, sort) {
  var copy = (list || []).slice()
  copy.sort(function(a, b) {
    if (sort === "name") return compareNames(a, b)
    if (sort === "kind") {
      var ka = kindKey(a), kb = kindKey(b)
      return ka < kb ? -1 : ka > kb ? 1 : compareNames(a, b)
    }
    var field = sort === "modified" || sort === "created" ? sort : "added"
    return (b[field] - a[field]) || compareNames(a, b)
  })
  return copy
}

var IMAGE_EXT = ["png", "jpg", "jpeg", "gif", "webp", "bmp", "avif", "heic", "heif", "tif", "tiff", "svg", "ico", "jxl"]

var MIME_ICONS = {
  pdf: "application-pdf",
  zip: "application-zip", "7z": "application-x-7z-compressed", rar: "application-x-rar",
  tar: "application-x-tar", gz: "application-x-compressed-tar", tgz: "application-x-compressed-tar",
  xz: "application-x-xz", zst: "application-zstd", bz2: "application-x-bzip",
  iso: "application-x-cd-image", img: "application-x-raw-disk-image",
  deb: "application-x-deb", rpm: "application-x-rpm", appimage: "application-x-executable",
  exe: "application-x-ms-dos-executable", msi: "application-x-msi", dmg: "application-x-apple-diskimage",
  json: "application-json", xml: "application-xml", yaml: "application-x-yaml", yml: "application-x-yaml",
  toml: "text-x-toml", ini: "text-x-generic",
  txt: "text-plain", log: "text-x-log", md: "text-markdown", csv: "text-csv",
  html: "text-html", htm: "text-html", css: "text-css",
  js: "application-javascript", ts: "text-x-typescript", py: "text-x-python", rb: "application-x-ruby",
  sh: "application-x-shellscript", go: "text-x-go", rs: "text-rust", c: "text-x-csrc", cpp: "text-x-c++src",
  doc: "application-msword", docx: "application-vnd.openxmlformats-officedocument.wordprocessingml.document",
  odt: "application-vnd.oasis.opendocument.text",
  xls: "application-vnd.ms-excel", xlsx: "application-vnd.openxmlformats-officedocument.spreadsheetml.sheet",
  ods: "application-vnd.oasis.opendocument.spreadsheet",
  ppt: "application-vnd.ms-powerpoint", pptx: "application-vnd.openxmlformats-officedocument.presentationml.presentation",
  odp: "application-vnd.oasis.opendocument.presentation",
  epub: "application-epub+zip", ics: "text-calendar", vcf: "text-vcard",
  ttf: "font-ttf", otf: "font-otf", woff: "font-woff", woff2: "font-woff",
  mp3: "audio-mpeg", flac: "audio-flac", ogg: "audio-x-vorbis+ogg", wav: "audio-x-wav", m4a: "audio-mp4", opus: "audio-x-opus+ogg",
  mp4: "video-mp4", mkv: "video-x-matroska", webm: "video-webm", mov: "video-quicktime", avi: "video-x-msvideo"
}

function extension(name) {
  var s = String(name || "")
  var dot = s.lastIndexOf(".")
  return dot > 0 ? s.slice(dot + 1).toLowerCase() : ""
}

function isImage(name) {
  return IMAGE_EXT.indexOf(extension(name)) >= 0
}

// Freedesktop mimetype icon name for a file, or "folder" for a directory.
function iconName(name, isDir) {
  if (isDir) return "folder"
  var ext = extension(name)
  if (MIME_ICONS[ext]) return MIME_ICONS[ext]
  if (IMAGE_EXT.indexOf(ext) >= 0) return "image-x-generic"
  return "text-x-generic"
}

// A file:// URL for a local path, with every path segment percent-encoded so
// names with spaces, '#' or '?' survive a drop into another app.
function fileUrl(path) {
  return "file://" + String(path).split("/").map(encodeURIComponent).join("/")
}

if (typeof module !== "undefined") {
  module.exports = {
    SORTS: SORTS, VIEWS: VIEWS, DEFAULTS: DEFAULTS,
    GRID_MAX_COLUMNS: GRID_MAX_COLUMNS, GRID_MAX_ROWS: GRID_MAX_ROWS, LIST_MAX_ROWS: LIST_MAX_ROWS, gridIconSize: gridIconSize,
    fanPoint: fanPoint, fanCapacity: fanCapacity, effectiveView: effectiveView, gridColumns: gridColumns,
    normalizeSettings: normalizeSettings, parseStat: parseStat, sortEntries: sortEntries,
    extension: extension, isImage: isImage, iconName: iconName, fileUrl: fileUrl
  }
}
