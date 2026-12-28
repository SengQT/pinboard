# Pinboard

A sticky note pinned to your desktop, so you see what you want to do every time you open the laptop.
For Hyprland, made with [Quickshell](https://quickshell.org).

![An empty desktop with a crooked note pinned at the top right](screenshots/desktop.webp)

It drops in, gets pinned and swings a little. Click it to write, tick something off, and `Esc` pins it back:

![The note dropping in, opening in the middle and an item being ticked off](screenshots/demo.webp)

| To do | Done |
|---|---|
| ![The open note with five things to do](screenshots/writing.webp) | ![Finished things, grouped by day, with the time added and finished](screenshots/done.webp) |

## Use

| Do this | Result |
|---|---|
| Click the note | Opens it in the middle. Type and press Enter to add, click a line to tick it off, `Esc` pins it back |
| **Done** | What you finished, with the date and time added and finished. Click a line to put it back |
| **Export to spreadsheet** | Saves everything as an `.xlsx` in your Documents folder and opens it |
| `Super + N` | Shows or hides the note |

It drops in at login and after opening the lid. The arrow moves a line to the top; the bin deletes it, with an undo until you close the note.

With the keyboard: `↓` goes to the list, `Space` ticks off, `Ctrl + ↑` moves to the top, `Delete` deletes, `Esc` closes.

## Settings

The note moves at 60 frames per second. For a faster screen, create `~/.config/pinboard/config.json`:

```json
{ "fps": 144 }
```

Any whole number from 30 to 240 works. Your screen and Hyprland can still hold it lower. Restart Pinboard or log in again after creating the file.

## With or without a GPU

One version for both. It draws on the processor, so it needs no graphics card or driver, and uses about 30 to 45 MB of memory.

## Install

Needs `quickshell`, `python`, `xdg-user-dirs`, `libnotify`, Adwaita Sans and JetBrainsMono Nerd Font.

- With [sakura-dotfiles](https://github.com/SengQT/sakura-dotfiles-rework-by-seng): `./install.sh pinboard` in that repo.
- Without: run `./install.sh` here, then add this to `~/.config/hypr/hyprland.lua` and log in again:

```lua
dofile(os.getenv("HOME") .. "/.config/quickshell/pinboard/hypr.lua")
```

It uses the colours of the current sakura theme, or Pixel Sakura's if there is none.
Your list is the text file `~/.local/share/pinboard/todo.txt`.
