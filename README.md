# Stacks for Omarchy

Mac-like dock stacks for the [Omarchy](https://omarchy.org) shell. Click a
stack in the dock and the newest files of its folder fan out above the icon:

- click a file to open it
- drag a file into any app (the fan gets out of the way while you drag)
- click the pill at the top to open the folder, or see how many more there are
- right click the stack for its options, as on a Mac: sort by Name, Date
  Added, Date Modified, Date Created or Kind, and view as Fan, Grid, List or
  Automatic (a fan when everything fits, else a grid). Choices are kept per
  folder
- in Grid and List, folders open in place with a back button; Ctrl or Super
  with + and - resize grid icons
- Escape or a click anywhere else closes the stack; arrow keys and Enter work
  too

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
