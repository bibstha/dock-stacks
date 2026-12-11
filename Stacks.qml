import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "FanModel.js" as FanModel

// Mac-like dock stacks. `omarchy-stack <folder>` summons this overlay with
// the pointer position of the dock click, and the folder's items open above
// that point as a fan, a grid or a list. Click an item to open it, drag it
// into any app, right click for sort and view options. A click anywhere else
// or Escape closes the stack.
Item {
  id: root

  property var shell: null
  property var manifest: null

  property bool opened: false
  property bool loaded: false
  property bool dragging: false
  property string rootDir: ""
  property string dir: ""
  property var history: []
  property string title: ""
  property real pointerX: -1
  property real pointerY: -1
  property int limit: 12
  property var listing: []
  property int selected: -1

  property var allSettings: ({})
  readonly property var settings: FanModel.normalizeSettings(allSettings[rootDir])
  // Grid icon size in logical pixels, shared by every stack.
  readonly property int gridIcon: FanModel.gridIconSize(allSettings._grid ? allSettings._grid.iconSize : undefined)
  readonly property var entries: FanModel.sortEntries(listing, settings.sort)
  readonly property string view: FanModel.effectiveView(settings.view, entries.length, capacity)

  property bool optionsOpen: false
  property real optionsX: 0
  property real optionsY: 0

  // The window showing the stack (one stays mapped per screen, so opening
  // needs no new surface), and its canvas and key handler.
  property var activeScreen: null
  property Item canvas: null
  property Item keysItem: null
  property bool showing: false
  readonly property real cw: canvas ? canvas.width : (activeScreen ? activeScreen.width : 0)
  readonly property real ch: canvas ? canvas.height : (activeScreen ? activeScreen.height : 0)
  readonly property bool canGoBack: history.length > 0
  readonly property string dirTitle: canGoBack ? dir.split("/").pop() : title
  readonly property bool revealed: opened && loaded && canvas !== null

  readonly property int iconSize: Style.space(60)
  readonly property int step: Style.space(68)
  readonly property int radius: Style.space(4200)
  readonly property int labelMax: Style.space(260)
  readonly property int pillHeight: Math.max(Style.space(26), Style.font.body + Style.space(10))

  readonly property color pillColor: withAlpha(Commons.Color.menu.background, 0.9)
  readonly property color pillText: Commons.Color.menu.text
  readonly property color pillBorder: withAlpha(Commons.Color.menu.border, 0.25)
  readonly property color hotColor: Commons.Color.accent
  readonly property color hotText: Commons.Color.menu.background

  // Where the stack opens, in the overlay's own coordinates: above the dock
  // icon that was clicked, or bottom center when the pointer is unknown.
  readonly property var monitor: activeScreen
  readonly property real pointerLocalX: monitor && pointerX >= 0 ? pointerX - monitor.x : cw / 2
  readonly property real pointerLocalY: monitor && pointerY >= 0 ? pointerY - monitor.y : ch - Style.space(40)
  readonly property real baseX: Math.max(labelMax + iconSize, Math.min(cw - iconSize * 4, pointerLocalX))
  readonly property real baseY: Math.max(step * 3, Math.min(ch - iconSize * 0.5, pointerLocalY - iconSize * 0.7))
  readonly property real cardBottom: Math.max(Style.space(200), pointerLocalY - iconSize * 0.6)
  // The dock's strip, from just above the clicked icon down: the stack takes
  // no input there, so the dock keeps its hover (and stays out) and its
  // clicks work. Clicking the same stack's icon closes it, as on a Mac.
  readonly property real dockTop: pointerY >= 0 && monitor ? Math.max(0, pointerLocalY - iconSize * 0.45) : ch
  property var openedOver: null
  readonly property int capacity: FanModel.fanCapacity(baseY, step, Style.space(16), pillHeight + Style.space(24), limit)

  readonly property string cacheHome: Quickshell.env("XDG_CACHE_HOME") || (Quickshell.env("HOME") + "/.cache")
  readonly property string thumbDir: cacheHome + "/omarchy-stacks/thumbnails"
  readonly property string sharedThumbDir: cacheHome + "/thumbnails/large"
  // Names of the cached thumbnails that exist: "own/<key>.png", "fd/<md5>.png".
  property var thumbSet: ({})
  property bool listed: false
  property bool scanned: false
  readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/omarchy-stacks"

  function withAlpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }

  function open(payloadJson) {
    var payload = ({})
    try { payload = JSON.parse(payloadJson || "{}") } catch (e) { payload = ({}) }
    var nextDir = String(payload.dir || "").replace(/\/+$/, "")
    if (!nextDir || nextDir[0] !== "/") { root.dismiss(); return }
    // The dock icon of the open stack, clicked again: close it.
    if (root.opened && nextDir === root.rootDir) { root.dismiss(); return }

    closeTimer.stop()
    // Another folder: drop the old view first, so the new one is built once,
    // with its own items.
    if (nextDir !== root.rootDir) root.loaded = false
    root.dragging = false
    root.optionsOpen = false
    root.selected = -1
    root.history = []
    root.rootDir = nextDir
    if (root.seenDirs.indexOf(nextDir) < 0) root.seenDirs = root.seenDirs.concat([nextDir])
    root.title = String(payload.title || nextDir.split("/").pop() || nextDir).slice(0, 80)
    root.pointerX = Number(payload.x) >= 0 ? Number(payload.x) : -1
    root.pointerY = Number(payload.y) >= 0 ? Number(payload.y) : -1
    root.limit = Math.max(1, Math.min(40, Number(payload.limit) || 12))
    root.activeScreen = root.screenAt(root.pointerX, root.pointerY)
    root.list(nextDir)

    root.openedOver = Hyprland.activeToplevel
    root.showing = true
    root.opened = true
    Qt.callLater(function() { if (root.keysItem) root.keysItem.forceActiveFocus() })
  }

  // The screen under the pointer, else the focused one.
  function screenAt(x, y) {
    var screens = Quickshell.screens
    for (var i = 0; i < screens.length; i++) {
      var s = screens[i]
      if (x >= s.x && x < s.x + s.width && y >= s.y && y < s.y + s.height) return s
    }
    var focused = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""
    for (var j = 0; j < screens.length; j++) if (screens[j].name === focused) return screens[j]
    return screens.length ? screens[0] : null
  }

  // The shell calls this from hide(); let the stack fold back before the
  // overlay goes away.
  function close() {
    if (!root.opened) return
    root.opened = false
    root.optionsOpen = false
    closeTimer.restart()
  }

  function dismiss() {
    if (root.shell && typeof root.shell.hide === "function")
      root.shell.hide((root.manifest && root.manifest.id) || "bibstha.stacks")
    else root.close()
  }

  // Moving between folders keeps the old items up until the new ones arrive,
  // so the panel doesn't blink.
  // The last listing of each folder, shown at once on the next open while a
  // fresh one is read.
  property var listingCache: ({})

  function list(path, keep) {
    root.dir = path
    var cached = root.listingCache[path]
    if (cached) {
      root.listing = cached
      root.listed = true
      root.loaded = true
    } else if (!keep) {
      root.loaded = false
      root.listing = []
      root.listed = false
    }
    lister.target = path
    // Starting a process stalls the shell for a moment, so with a cached
    // listing on screen the refresh waits until the stack has opened.
    if (cached) refreshTimer.restart()
    else root.refresh()
  }

  // Folders kept current in the background: those with saved settings and
  // those opened since the shell started. A change re-reads the folder, so
  // the cached listing is already up to date at the next open.
  property var seenDirs: []
  readonly property var watchedDirs: {
    var out = []
    var add = function(d) { if (d && d[0] === "/" && out.indexOf(d) < 0 && out.length < 16) out.push(d) }
    for (var k in root.allSettings) add(k)
    for (var i = 0; i < root.seenDirs.length; i++) add(root.seenDirs[i])
    return out
  }
  property var staleDirs: []
  onWatchedDirsChanged: root.watch()

  // The folders the running watcher covers. Changed only when the set does
  // (settings are rewritten on every change), and the watcher restarts on
  // the next tick: stopping and starting it in one go drops its output.
  property var watching: []

  function watch() {
    if (root.watchedDirs.join("\n") === root.watching.join("\n")) return
    watcher.running = false
    root.watching = root.watchedDirs
    Qt.callLater(function() { watcher.running = root.watching.length > 0 })
    root.staleDirs = root.watchedDirs.filter(function(d) { return !root.listingCache[d] })
    if (root.staleDirs.length) staleTimer.restart()
  }

  function markStale(path) {
    path = String(path || "").replace(/\/+$/, "")
    if (!path || root.staleDirs.indexOf(path) >= 0) { staleTimer.restart(); return }
    root.staleDirs = root.staleDirs.concat([path])
    staleTimer.restart()
  }

  Process {
    id: watcher
    command: ["bash", "-c",
      "ds=(); for d in \"$@\"; do [ -d \"$d\" ] && ds+=(\"$d\"); done; [ ${#ds[@]} -gt 0 ] || exit 0; "
      + "exec inotifywait -m -q -e create,delete,moved_to,moved_from,close_write,attrib --format '%w' -- \"${ds[@]}\"",
      "omarchy-stack"].concat(root.watching)
    stdout: SplitParser { onRead: data => root.markStale(data) }
  }

  // Waits for a burst of changes (a download writing) to settle.
  Timer {
    id: staleTimer
    interval: 250
    onTriggered: root.refreshStale()
  }

  function refreshStale() {
    if (backgroundLister.running || root.staleDirs.length === 0) return
    var dirs = root.staleDirs.slice()
    var next = dirs.shift()
    root.staleDirs = dirs
    // The folder on screen: the regular refresh updates it in place.
    if (root.opened && next === root.dir) root.refresh()
    else {
      backgroundLister.target = next
      backgroundLister.running = true
    }
    if (dirs.length) staleTimer.restart()
  }

  Process {
    id: backgroundLister
    property string target: ""
    command: lister.command.slice(0, -1).concat([target])
    stdout: StdioCollector {
      onStreamFinished: {
        var path = backgroundLister.target
        var fresh = FanModel.parseStat(text, path)
        root.storeListing(path, fresh)
        if (path === root.dir && !root.opened && JSON.stringify(fresh) !== JSON.stringify(root.listing)) root.listing = fresh
        // New images get their thumbnails now rather than at the next open.
        if (root.scanned) root.makeThumbnails(FanModel.sortEntries(fresh, "added"))
      }
    }
    onExited: if (root.staleDirs.length) staleTimer.restart()
  }

  function storeListing(path, fresh) {
    var next = ({})
    for (var k in root.listingCache) next[k] = root.listingCache[k]
    next[path] = fresh
    root.listingCache = next
  }

  function refresh() {
    if (!thumbScan.running) thumbScan.running = true
    lister.running = false
    lister.running = true
  }

  Timer {
    id: refreshTimer
    interval: 260
    onTriggered: root.refresh()
  }

  function enterFolder(path) {
    root.history = root.history.concat([root.dir])
    root.selected = -1
    root.list(path, true)
  }

  function goBack() {
    if (!root.canGoBack) return
    var h = root.history.slice()
    var prev = h.pop()
    root.history = h
    root.selected = -1
    root.list(prev, true)
  }

  function openPath(path) {
    root.dismiss()
    Quickshell.execDetached(["xdg-open", path])
  }

  // At (x, y) in the overlay; without a point, beside the dock icon.
  function showOptions(x, y) {
    root.optionsX = x === undefined || x === "" ? root.pointerLocalX + Style.space(12) : Number(x)
    root.optionsY = y === undefined ? root.cardBottom : Number(y)
    root.optionsOpen = true
  }

  function setSetting(key, value) {
    var next = ({})
    for (var k in root.allSettings) next[k] = root.allSettings[k]
    var mine = FanModel.normalizeSettings(next[root.rootDir])
    mine[key] = value
    next[root.rootDir] = mine
    root.saveSettings(next)
    root.optionsOpen = false
    root.selected = -1
  }

  function saveSettings(next) {
    root.allSettings = next
    settingsFile.setText(JSON.stringify(next, null, 2) + "\n")
  }

  // Ctrl or Super with + and - size the grid's icons, as on a Mac.
  function resizeGrid(delta) {
    var next = ({})
    for (var k in root.allSettings) next[k] = root.allSettings[k]
    next._grid = { iconSize: FanModel.gridIconSize(root.gridIcon + delta) }
    root.saveSettings(next)
  }

  // For `omarchy-shell shell call bibstha.stacks setView grid` while a
  // stack is open.
  function setView(value) { if (root.rootDir && FanModel.VIEWS.indexOf(value) >= 0) root.setSetting("view", value) }
  function setSort(value) { if (root.rootDir && FanModel.SORTS.indexOf(value) >= 0) root.setSetting("sort", value) }

  function thumbnailKey(entry) { return Qt.md5(entry.path + "\n" + entry.modified) }

  function thumbnailSources(entry, url) {
    var out = []
    var own = root.thumbnailKey(entry) + ".png"
    if (root.thumbSet["own/" + own]) out.push("file://" + root.thumbDir + "/" + own)
    var shared = Qt.md5(url) + ".png"
    if (root.thumbSet["fd/" + shared]) out.push("file://" + root.sharedThumbDir + "/" + shared)
    out.push(url)
    return out
  }

  // Makes small thumbnails for the images that have none yet, in the
  // background at low priority, then picks them up.
  function makeThumbnails(entries) {
    if (thumbMaker.running) return
    var args = []
    var list = entries || root.entries
    for (var i = 0; i < list.length && args.length < 400; i++) {
      var e = list[i]
      if (e.isDir || !FanModel.isImage(e.name)) continue
      var own = root.thumbnailKey(e) + ".png"
      if (root.thumbSet["own/" + own] || root.thumbSet["fd/" + Qt.md5(FanModel.fileUrl(e.path)) + ".png"]) continue
      args.push(root.thumbDir + "/" + own, e.path)
    }
    if (args.length === 0) return
    thumbMaker.pairs = args
    thumbMaker.running = true
  }

  function iconSources(entry) {
    var name = FanModel.iconName(entry.name, entry.isDir)
    var group = entry.isDir ? "places" : "mimetypes"
    return [
      "/usr/share/icons/breeze/" + group + "/64/" + name + ".svg",
      Quickshell.iconPath(name, true),
      Quickshell.iconPath(entry.isDir ? "folder" : "text-x-generic", true)
    ].filter(function(s) { return !!s })
  }

  // How many items the keyboard can walk in this view, counting the fan's
  // "Open in Files" button as the last.
  function selectable() {
    if (root.view === "fan") return Math.min(root.entries.length, root.capacity) + 1
    return Math.min(root.entries.length, 600)
  }

  function activateSelected() {
    var n = root.selectable()
    if (root.selected < 0 || root.selected >= n) return
    if (root.view === "fan" && root.selected === n - 1) { root.openPath(root.dir); return }
    var entry = root.entries[root.selected]
    if (entry.isDir && root.view !== "fan") root.enterFolder(entry.path)
    else root.openPath(entry.path)
  }

  // Lists a folder without following anything outside it: one stat call over
  // its visible entries, NUL-separated so any file name survives.
  Process {
    id: lister
    property string target: ""
    command: ["bash", "-c", "cd -- \"$1\" 2>/dev/null || exit 0; shopt -s nullglob; set -- *; [ $# -gt 0 ] || exit 0; exec stat --printf '%Z\\t%W\\t%Y\\t%F\\t%n\\0' -- \"$@\" 2>/dev/null", "omarchy-stack", target]
    stdout: StdioCollector {
      onStreamFinished: {
        if (lister.target !== root.dir) return
        var fresh = FanModel.parseStat(text, root.dir)
        root.storeListing(root.dir, fresh)
        // Unchanged since the cached copy: keep what's on screen as it is.
        if (!root.listed || JSON.stringify(fresh) !== JSON.stringify(root.listing)) root.listing = fresh
        root.listed = true
        root.loaded = true
        if (root.scanned) root.makeThumbnails()
      }
    }
  }

  Process {
    id: thumbScan
    command: ["bash", "-c", "ls -1 -- \"$1\" 2>/dev/null | sed 's|^|own/|'; ls -1 -- \"$2\" 2>/dev/null | sed 's|^|fd/|'", "omarchy-stack", root.thumbDir, root.sharedThumbDir]
    stdout: StdioCollector {
      onStreamFinished: {
        var set = ({})
        var lines = String(text || "").split("\n")
        for (var i = 0; i < lines.length; i++) if (lines[i]) set[lines[i]] = true
        root.thumbSet = set
        if (root.scanned) return
        root.scanned = true
        if (root.listed) root.makeThumbnails()
      }
    }
  }

  // Pairs of (thumbnail, image). ImageMagick or libvips, whichever is there;
  // without either, icons just decode the full image.
  Process {
    id: thumbMaker
    property var pairs: []
    command: ["nice", "-n", "15", "bash", "-c",
      "if command -v magick >/dev/null; then gen() { magick \"$2[0]\" -auto-orient -thumbnail 256x256 -strip \"$1.tmp.png\"; }; "
      + "elif command -v vipsthumbnail >/dev/null; then gen() { vipsthumbnail \"$2\" -s 256 -o \"$1.tmp.png\"; }; else exit 0; fi; "
      + "mkdir -p -- \"$(dirname -- \"$1\")\" || exit 0; "
      + "while [ $# -ge 2 ]; do [ -e \"$1\" ] || { gen \"$1\" \"$2\" 2>/dev/null && mv -f -- \"$1.tmp.png\" \"$1\"; rm -f -- \"$1.tmp.png\"; }; shift 2; done",
      "omarchy-stack"].concat(pairs)
    onExited: { thumbScan.running = false; thumbScan.running = true }
  }

  FileView {
    id: settingsFile
    path: root.stateDir + "/settings.json"
    atomicWrites: true
    printErrors: false
    blockLoading: true
    onLoaded: {
      try {
        var parsed = JSON.parse(text() || "{}")
        root.allSettings = parsed && typeof parsed === "object" ? parsed : ({})
      } catch (e) { root.allSettings = ({}) }
    }
  }

  Component.onCompleted: {
    Quickshell.execDetached(["mkdir", "-p", root.stateDir])
    thumbScan.running = true
    root.watch()
  }

  // Another app taking focus (one launched from the dock, say) closes the
  // stack, as on a Mac.
  Connections {
    target: Hyprland
    function onActiveToplevelChanged() {
      if (root.opened && Hyprland.activeToplevel && Hyprland.activeToplevel !== root.openedOver) root.dismiss()
    }
    function onRawEvent(event) {
      if (root.opened && event.name === "openwindow") root.dismiss()
    }
  }

  Timer {
    id: closeTimer
    interval: Style.duration(140)
    // The view stays built (hidden) for the next open, which then only has
    // to show it.
    onTriggered: {
      root.showing = false
      root.dragging = false
    }
  }

  Variants {
    model: Quickshell.screens

    delegate: Component {
      PanelWindow {
        id: panel
        required property var modelData
        readonly property bool current: root.showing && root.activeScreen === modelData

        screen: modelData
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "bibstha-stacks"
        WlrLayershell.keyboardFocus: current && root.opened ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        // Mapped all the time but takes no input until it shows a stack; while a
        // file is dragged out it takes none either, so the drop lands on
        // whatever window is under the pointer.
        mask: current && !root.dragging ? inputRegion : noInput

        onCurrentChanged: if (current) {
          root.canvas = canvas
          root.keysItem = keys
        }

        Region { id: noInput }
        Region {
          id: inputRegion
          item: canvas
          Region {
            intersection: Intersection.Subtract
            x: 0
            y: Math.round(root.dockTop)
            width: Math.round(canvas.width)
            height: Math.max(0, Math.round(canvas.height - root.dockTop))
          }
        }

        Item {
          id: canvas
          anchors.fill: parent
          visible: panel.current
          opacity: root.dragging ? 0 : 1

          MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onPressed: root.dismiss()
          }

          Item {
            id: keys
            anchors.fill: parent
            focus: true
            Keys.onPressed: function(event) {
              var n = root.selectable()
              var fan = root.view === "fan"
              var cols = FanModel.gridColumns(Math.min(root.entries.length, 600))
              var mod = (event.modifiers & Qt.ControlModifier) || (event.modifiers & Qt.MetaModifier)
              if (mod && root.view === "grid" && (event.key === Qt.Key_Plus || event.key === Qt.Key_Equal)) {
                root.resizeGrid(8)
              } else if (mod && root.view === "grid" && event.key === Qt.Key_Minus) {
                root.resizeGrid(-8)
              } else if (event.key === Qt.Key_Escape) {
                if (root.optionsOpen) root.optionsOpen = false
                else root.dismiss()
              } else if (event.key === Qt.Key_Backspace || (event.key === Qt.Key_Left && root.view === "list")) {
                root.goBack()
              } else if (event.key === Qt.Key_Up) {
                var up = root.view === "grid" ? -cols : (fan ? 1 : -1)
                root.selected = root.selected < 0 ? (fan ? 0 : n - 1) : Math.max(0, Math.min(n - 1, root.selected + up))
              } else if (event.key === Qt.Key_Down) {
                var down = root.view === "grid" ? cols : (fan ? -1 : 1)
                root.selected = root.selected < 0 ? 0 : Math.max(0, Math.min(n - 1, root.selected + down))
              } else if (root.view === "grid" && (event.key === Qt.Key_Left || event.key === Qt.Key_Right)) {
                var forward = event.key === Qt.Key_Right ? !Commons.I18n.rightToLeft : Commons.I18n.rightToLeft
                root.selected = Math.max(0, Math.min(n - 1, root.selected + (forward ? 1 : -1)))
              } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                root.activateSelected()
              } else {
                return
              }
              event.accepted = true
            }
          }

          Loader {
            anchors.fill: parent
            active: panel.modelData === root.activeScreen && root.loaded && root.view === "fan"
            sourceComponent: FanView { stack: root }
          }

          Loader {
            anchors.fill: parent
            active: panel.modelData === root.activeScreen && root.loaded && root.view === "grid"
            sourceComponent: Item { GridPanel { stack: root } }
          }

          Loader {
            anchors.fill: parent
            active: panel.modelData === root.activeScreen && root.loaded && root.view === "list"
            sourceComponent: Item { ListPanel { stack: root } }
          }

          // Clicks beside the options menu close just the menu.
          MouseArea {
            anchors.fill: parent
            visible: root.optionsOpen
            acceptedButtons: Qt.AllButtons
            onPressed: root.optionsOpen = false
          }

          OptionsMenu {
            visible: root.optionsOpen
            stack: root
            atX: root.optionsX
            atY: root.optionsY
          }
        }
      }
    }
  }
}
