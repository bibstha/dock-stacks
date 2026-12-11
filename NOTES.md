# Design notes

How Stacks tries to match macOS Dock stacks, what was found, and what is
still a guess. Update this when a number gets checked on a real Mac.

## Behavior taken from macOS

- Right-clicking (Control-clicking) a stack shows its options: **Sort by**
  (Name, Date Added, Date Modified, Date Created, Kind), **Display as**
  (Folder, Stack) and **View content as** (Fan, Grid, List, Automatic).
  [Apple: Organize files in stacks][apple-stacks],
  [OSXDaily: stack view styles][osxdaily]
- **Fan** shows part of the folder on an arc rising from the dock icon. The
  closest items follow the sort order, and the top button opens the folder in
  the file manager ("N more in Finder" when items don't fit).
  [MacSales: use Dock stacks][macsales]
- **Grid** is a scrollable panel of icons. Folders open inside the grid,
  with a back button. Grid stacks have scrolled since 10.6 Snow Leopard.
  [Wikipedia: Stacks][wiki-stacks]
- **List** is a menu-like list, and folders open without leaving it.
  [MacSales: use Dock stacks][macsales]
- **Automatic** picks Fan or Grid by how many items the stack has.
  [OSXDaily: stack view styles][osxdaily]
- Grid icon size can be changed from the keyboard, as older OS X allowed. Here
  it is Ctrl or Super with `+` or `-`, saved for every stack.
  [O'Reilly: Setting up the Dock][oreilly]

### Not matched

- **Display as Folder or Stack** changes the dock icon itself. The Omarchy
  dock draws its own icons and has no hook for this, so it is left out.
- The dock hides while the pointer is over an open stack, if it is set to
  auto-hide. A plugin can't hold the Omarchy dock open, and the dock has no
  hook for it. The stack does leave the dock's strip alone, so the dock stays
  up while the pointer is on it and its clicks still work: clicking the same
  stack again closes it, and another app taking focus closes it too.
- When a stack opens, the dock pulses its icon and, after 2 seconds, shows
  "Launching <name>", because it waits for a window that a stack never opens.
  A clone of `omarchy.osd` can drop that message; the pulse needs a dock
  change.
- The options live inside the open stack, not on the dock icon's right-click
  menu. That menu is built into the Omarchy dock, and it has no way to add
  entries from a `.desktop` file.
- Mac "Date Added" is Spotlight metadata. Linux has no equivalent, so this
  uses the inode change time. It changes when a file is moved or renamed
  into the folder, which is close. It also changes on chmod or chown, which a
  Mac would ignore.

## Grid size

No source gives the exact size of the macOS grid stack: columns, rows before
it scrolls, or icon size. The forum threads and guides only say that it
scrolls and that icon size could be changed. So these are deliberate,
compact defaults, chosen so the grid reads as a popover above the dock and
not a window:

| Setting | Value | Why |
|---|---|---|
| Columns | 3 to 5, about √n | Grows with the item count but stays roughly square; macOS grids look about 4–5 wide for a busy Downloads folder |
| Visible rows | at most 4, then scroll | Keeps the panel in the lower part of the screen, near the dock |
| List rows | at most 12, then scroll | The same idea for List: a menu-sized popover, not a column the height of the screen |
| Icon | 56 px (32–96, steps of 8) | Smaller than Finder's 64 px icon view default, close to how a Dock grid looks; 48 made wide screenshots too thin to read |
| Cell | icon + 56 wide, icon + 14 + two label lines tall | Room for about 15 characters a line in the theme's monospace font; narrower cells cut names to their first word |

With the defaults, a full grid is about 580 × 470 logical px.

To check: open a Downloads grid stack on a current Mac with a known item
count. Note the visible columns and rows, measure an icon against the Dock,
and update the table and `GRID_*` in `FanModel.js`.

## Polish (Apple HIG conventions)

- **Pointer:** the plain arrow over items, as in Finder and the Dock. Only
  link-style buttons ("Open in Files", back) are links, drawn in the accent
  color.
- **Hover:** the fan highlights the name pill in the accent color, and the
  grid and list show a soft rounded tile. Icons don't grow on hover, since
  macOS stacks don't do that.
- **Press:** an icon dims to 60% while held, as Finder dims a pressed icon.
- **Names:** the fan and list use one line, shortened in the middle so the
  extension and timestamp stay. The grid uses Finder's rule: break between
  words (after `-`, `_`, `.`), at most two lines, shortened in the middle.
- **Depth:** soft shadows under fan pills, fan icons and panels, so they
  separate from busy windows behind them. There is no scrim, as on macOS.
- **Spacing:** an 8 px rhythm for padding and gaps.
- **Motion:** about 180 ms in and 120 ms out, eased out, and it respects
  Omarchy's animations toggle.
- **Type and color:** these follow the Omarchy theme, not San Francisco and
  the macOS appearance, so stacks match the rest of the desktop.

## Speed

On a Mac a stack opens with no delay, because the Dock itself draws it. Here
a dock click goes through the dock's app launcher, so the work inside the
plugin has to be as small as possible. Measured from the request to the first
frame:

| | Before | Now |
|---|---|---|
| Reopen the same stack | 50–370 ms | ~0 ms |
| Switch to another stack | 50–630 ms | 15–35 ms |

What made the difference:

- **A surface that stays mapped.** There is one transparent layer per screen,
  and it takes no input while idle. Opening a stack no longer waits for the
  compositor to create a surface and report its size and scale.
- **The last view stays built.** Reopening only shows it again and plays the
  animation.
- **The listing is cached per folder and kept current.** The stack draws
  from the cached listing at once. `inotifywait` (an Omarchy dependency)
  watches each stack folder, and a change re-reads the folder and makes
  thumbnails for new images in the background, so a fresh download is
  already there at the next click. A refresh after the opening animation
  covers anything the watcher missed.
- **The drag image loads only when a drag starts.** A QML `Drag.imageSource`
  loads synchronously, and a dozen full-size 4K screenshots took about
  300 ms. It now uses the small cached thumbnail.
- **Shadows are pre-blurred images** (`assets/shadow-*.png`, nine-patch), not
  live blur effects, which are slow to create for a dozen rows.

What remains is the dock's launch path: `uwsm-app` → `gtk-launch` →
`omarchy-stack` takes about 100 ms before the plugin hears anything. A
keybinding that runs `omarchy-stack` directly skips it, taking about 20 ms.

## Fan geometry

Measured by eye against macOS screenshots, not from a spec:

- Items sit on a circle of radius 4200 px, so the top of a 12-item fan drifts
  about 100 px to the right.
- Each row is tilted half of the circle's slope. That is about 5° at the top,
  because the full slope looked too steep with long file names.
- Icons are 60 px with a 68 px step. The fan shows up to 12 items, fewer when
  the screen is short.
- The motion is a staggered 190 ms rise, with a 120 ms fold back.

[apple-stacks]: https://support.apple.com/guide/mac-help/organize-files-in-stacks-mh35846/10.15/mac
[osxdaily]: https://osxdaily.com/2015/04/05/control-stacks-display-style-mac-dock-osx/
[macsales]: https://eshop.macsales.com/blog/64838-use-dock-stacks-in-macos/
[wiki-stacks]: https://en.wikipedia.org/wiki/Stacks_(Mac_OS)
[oreilly]: https://www.oreilly.com/library/view/os-x-yosemite/9781491948484/ch04s02.html
