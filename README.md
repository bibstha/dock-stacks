# Stacks for Omarchy

Mac-like dock stacks for the [Omarchy](https://omarchy.org) shell. Click a
stack in the dock and the newest files of its folder fan out above the icon.

<p align="center">
  <img src="assets/screenshots/dock.jpg" width="720" alt="The Omarchy dock with the Downloads stack open: the newest files fan out above its icon">
</p>

## Features

### Fan

<img src="assets/screenshots/fan.jpg" width="300" align="right" alt="A fan of files rising from the Downloads stack, with one name highlighted">

The newest files rise from the dock icon on a gentle arc, as on a Mac.

- Click a file to open it.
- Drag a file into any app. The fan gets out of the way while you drag, so
  the drop lands in the window below.
- The round button on top opens the folder, and says how many more files
  there are when they don't all fit ("3 more in Files").
- Images show as thumbnails; other files get their file-type icon.

<br clear="right">

### Options on right click

<img src="assets/screenshots/menu.jpg" width="340" align="right" alt="The stack's right-click menu: Sort by and View content as, over the fan">

Right click a stack for its options, as on a Mac:

- **Sort by** Name, Date Added, Date Modified, Date Created or Kind
- **View content as** Fan, Grid, List or Automatic (a fan when everything
  fits, else a grid)
- **Open "Downloads"** in the file manager

Choices are kept per folder: Downloads can be a fan while Screenshots is a
list.

<br clear="right">

### Grid and List

<p>
  <img src="assets/screenshots/grid.jpg" width="49%" alt="Grid view: a panel of file icons above the dock">
  <img src="assets/screenshots/list.jpg" width="41%" alt="List view: a menu-like list of files, with a folder row">
</p>

- **Grid** is a scrolling panel of icons; **List** is a menu-like list.
- Folders open in place, with a back button.
- Ctrl or Super with + and - resize grid icons.

### Keyboard

Escape or a click anywhere else closes the stack. Arrow keys and Enter work
too.

## Details

Images show as thumbnails. Small copies are made in the background with
ImageMagick or libvips, when either is installed, and kept in
`~/.cache/omarchy-stacks`. Other files get their file-type icon (Breeze icons
when installed, else your icon theme). Labels and colors follow your Omarchy
theme. Per-folder choices are saved in `~/.local/state/omarchy-stacks`.

See [NOTES.md](NOTES.md) for how closely this follows macOS and where the
sizes come from.

## Install

```bash
git clone https://github.com/bibstha/omarchy-stacks ~/.local/share/omarchy-stacks
ln -s ~/.local/share/omarchy-stacks ~/.config/omarchy/plugins/bibstha.stacks
ln -s ~/.local/share/omarchy-stacks/bin/omarchy-stack ~/.local/bin/omarchy-stack
omarchy plugin enable bibstha.stacks
```

Needs `jq` and `hyprctl` (both ship with Omarchy).

## Put stacks in the dock

Copy the example launchers and pin them:

```bash
cp ~/.local/share/omarchy-stacks/applications/*.desktop ~/.local/share/applications/
```

Then pin `downloads-stack` and `screenshots-stack` from the dock's app grid,
or add them to `dock.pinned` in `~/.config/omarchy/shell.json`.

Any folder works:

```bash
omarchy-stack ~/Documents/Invoices "Invoices"
```

`omarchy-stack screenshots` follows `OMASNAP_SCREENSHOT_DIR` when set, else
`~/Pictures/Screenshots`. `OMARCHY_STACK_LIMIT` sets how many files the fan
shows (12 by default, fewer when the screen is short).

## How it works

`omarchy-stack` reads the pointer position from Hyprland and summons the
`bibstha.stacks` overlay plugin with the folder and that position. The plugin
lists the folder with one `stat` call, sorts it as chosen, and lays it out
as a fan, grid or list. Dragging uses the platform drag-and-drop with a
`text/uri-list` payload, and the overlay stops taking input while a drag is
in flight so the drop reaches the window underneath.

Tests for the layout and icon helpers: `node tests/fan-model.test.js`.

## License

MIT
