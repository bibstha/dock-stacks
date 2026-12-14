# Stacks for Omarchy

Mac-style folder stacks for the [Omarchy](https://omarchy.org) dock. Click a
folder in the dock and its newest files fan out above it.

> [!WARNING]
> **Built entirely by Claude (Anthropic's AI).** All of the code, docs and
> screenshots here were written by Claude. I haven't reviewed the code, and I
> take no responsibility for what it does. Use it at your own risk. The
> screenshots are mock-ups Claude made in a browser from the plugin's layout,
> not captures of the running plugin.

<p align="center">
  <img src="assets/screenshots/dock.jpg" width="720" alt="The Omarchy dock with the Downloads stack open: the newest files fan out above its icon">
</p>

## What it does

<img src="assets/screenshots/fan.jpg" width="300" align="right" alt="A fan of files rising from the Downloads stack, with one name highlighted">

- **Click a file** to open it.
- **Drag a file** into any app, like a browser upload or a chat window.
- **Click the round button** at the top to open the folder. If there are
  more files than fit, it says how many ("3 more in Files").
- Images show as thumbnails. Other files show their file-type icon.
- **Escape**, or a click anywhere else, closes the stack.

<br clear="right">

### Right-click for options

<img src="assets/screenshots/menu.jpg" width="340" align="right" alt="The stack's right-click menu: Sort by and View content as, over the fan">

- **Sort by** name, date added, date modified, date created or kind.
- **View as** Fan, Grid, List or Automatic (a fan when the files fit,
  otherwise a grid).
- **Open** the folder in your file manager.

Each folder remembers its own choice, so Downloads can be a fan while
Screenshots is a list.

<br clear="right">

### Grid and List

<p>
  <img src="assets/screenshots/grid.jpg" width="49%" alt="Grid view: a panel of file icons above the dock">
  <img src="assets/screenshots/list.jpg" width="41%" alt="List view: a menu-like list of files, with a folder row">
</p>

Both scroll when the folder is long. Click a subfolder to open it right
there, with a back button. In Grid, Ctrl + and Ctrl − make the icons bigger
or smaller.

## Install

```bash
git clone https://github.com/bibstha/omarchy-stacks ~/.local/share/omarchy-stacks
ln -s ~/.local/share/omarchy-stacks ~/.config/omarchy/plugins/bibstha.stacks
ln -s ~/.local/share/omarchy-stacks/bin/omarchy-stack ~/.local/bin/omarchy-stack
omarchy plugin enable bibstha.stacks
```

## Add stacks to the dock

Copy the two example launchers, Downloads and Screenshots:

```bash
cp ~/.local/share/omarchy-stacks/applications/*.desktop ~/.local/share/applications/
```

Then open the dock's app grid and pin **Downloads** and **Screenshots**.

To add another folder, copy one of those files, give it a new name, and
change two lines. Use the folder's full path:

```ini
Name=Invoices
Exec=omarchy-stack /home/you/Documents/Invoices Invoices
```

## Settings

- `OMARCHY_STACK_LIMIT` sets how many files the fan shows (12 by default).
- The Screenshots stack uses `OMASNAP_SCREENSHOT_DIR` if you set it,
  otherwise `~/Pictures/Screenshots`.

With ImageMagick or libvips installed, small thumbnails are made in the
background, so stacks full of big images open faster.

## How it works

Clicking a stack in the dock runs `omarchy-stack`, which tells the plugin
which folder to show and where you clicked. The plugin draws the stack in
your Omarchy theme. [NOTES.md](NOTES.md) covers how closely it follows
macOS and where the sizes come from.

Run the tests with `node tests/fan-model.test.js`.

## License

MIT, with no warranty of any kind (see [LICENSE](LICENSE)). The code was
written by Claude and has not been reviewed.
