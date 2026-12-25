## About this fork

This is a fork of [UltraStar Deluxe](https://github.com/UltraStar-Deluxe/USDX) with some additional features.

**Based on the original version:** 2026.12.1+dev, development state of 2026-12-25 (commit [`1931780`](https://github.com/UltraStar-Deluxe/USDX/commit/1931780))

Each change has its own branch based on the original game, and one branch contains all of them:

| Branch | Content |
|---|---|
| [`all-changes`](https://github.com/Gacek56/USDX/tree/all-changes) | **Complete version with all changes below** |
| [`file-encoding-tool`](https://github.com/Gacek56/USDX/tree/file-encoding-tool) | Finds song files that are not UTF-8, converts them and restores them from backups |
| [`song-folder-selection`](https://github.com/Gacek56/USDX/tree/song-folder-selection) | Choose a song folder before sing, party and jukebox |
| [`Polish_letters`](https://github.com/Gacek56/USDX/tree/Polish_letters) | Covers for the Polish letters when songs are sorted by artist or title |

The original description of the game follows below. Parts that were changed for this fork are marked with *(this fork)*.

---

# UltraStar Deluxe

[![Build Status](https://github.com/Gacek56/USDX/actions/workflows/main.yml/badge.svg?branch=all-changes)](https://github.com/Gacek56/USDX/actions/workflows/main.yml?query=branch%3Aall-changes)
[![License](https://img.shields.io/badge/license-GPL--2.0--or--later-blue.svg)](LICENSE)

Official Project Website: https://usdx.eu/

![UltraStar Deluxe Logo](https://github.com/UltraStar-Deluxe/USDX/blob/master/icons/ultrastardx-icon_256.png)


### 1. About
UltraStar Deluxe (USDX) is a free and open source karaoke game. It allows up to six players to sing along with music using microphones in order to score points, depending on the pitch of the voice and the rhythm of singing.
UltraStar Deluxe is a fork of the original UltraStar (developed by corvus5).
Many features have been added like party mode, theme support and support for more audio and video formats.
The improved stability and code quality of USDX enabled ports to Linux and macOS.

### 2. Installation
#### This version *(this fork)*
1. Open the [builds of `all-changes`](https://github.com/Gacek56/USDX/actions?query=branch%3Aall-changes) (GitHub login required) and choose the latest successful one.
2. Download the file for your system under *Artifacts*:
   - `UltraStarDeluxe-windows-portable-...`: Windows, unpack it to a new folder and start `ultrastardx.exe`
   - `UltraStarDeluxe-windows-installer-...`: Windows installer
   - `UltraStarDeluxe-linux-...`: Linux AppImage

There are no builds for macOS.

#### Original game
These installation channels contain the original game **without the changes of this fork**:
- installer (or portable version) for [the latest release](https://github.com/UltraStar-Deluxe/USDX/releases/latest)
- flatpak from [flathub](https://flathub.org/apps/eu.usdx.UltraStarDeluxe)
- Arch Linux [AUR](https://aur.archlinux.org/packages/ultrastardx-git)

### 3. Configuration
The options are stored in `config.ini`. All options of this fork can also be changed in the game.

#### File encoding tool *(this fork, branch `file-encoding-tool`)*
In the game: *Tools » File encoding*

| Option in section `[Game]` | Default | Meaning |
|---|---|---|
| `FileEncodingBackup` | `On` | Make a backup of the files before they are changed |
| `FileEncodingScores` | `On` | Also adjust scores and playlists to the corrected artist and title |
| `FileEncodingAtStart` | `Off` | Check the files in the background after the start |
| `FileEncodingRemoveEncoding`, `...Resolution`, `...Empty`, `...Album`, `...Source`, `...Youtube`, `...Length`, `...Fixer` | `Off` | Remove this header field, for example `#ENCODING` |

The backups are stored in the folder `songs_encoding_backup` next to the `songs` folder of the game, never inside of a song folder. They only contain the `.txt` files (and a copy of the scores and playlists), no music, videos or pictures.

#### Song folder selection *(this fork, branch `song-folder-selection`)*
In the game: *Tools » Options » Game*

| Option in section `[Game]` | Default | Meaning |
|---|---|---|
| `SongFolderMenu` | `On` | Show the folder selection before sing, party and jukebox |
| `SongFolder` | empty | The folder that was chosen last, empty for all songs |

The selection is shown if there are at least two folders with songs below the song directory.

#### Polish letters *(this fork, branch `Polish_letters`)*
There is no option. The covers are shown in the song selection if tabs are turned on and the songs are sorted by artist or title (*Tools » Options » Game*, or `Tabs=On` and `Sorting=Artist` or `Sorting=Title`).

#### Original game
- To set additional song directories change your config.ini like this:
```ini
  [Directories]
  SongDir1=C:\Users\My\Music\MyUSDXSongs
  SongDir2=F:\EvenMoreUSDXSongs
  SongDir...=... (some more directories)
```
- To enable joypad support change config.ini `Joypad=Off` to `Joypad=On`
- To enable 2 or 3 player each on 2 screens, disable the full screen mode, extend your desktop horizontally and set the resolution to fill one screen. Then, in the config.ini set `Screens=2` and restart the game.
- The primary folder for songs on macOS is `$HOME/Music/UltraStar Deluxe`, which is created when UltraStar Deluxe is run for the first time.
- On macOS, by default the `config.ini` file is created in `$HOME/Library/Application Support/UltraStarDeluxe` when UltraStar Deluxe is run for the first time.
- When running in borderless fullscreen mode, the monitor it runs on can be configured by setting `Graphics.PositionX/Y` to an offset in pixels.
- If installed via the flatpak package, the primary song folder is `~/.var/app/eu.usdx.UltraStarDeluxe/.ultrastardx/songs/` and the config.ini is located in `~/.var/app/eu.usdx.UltraStarDeluxe/.ultrastardx/` by default. To configure additional song directories, they first need to be made accessible to the flatpak app using the command: `flatpak override eu.usdx.UltraStarDeluxe --filesystem=/your/new/songfolder` - Afterwards, the directory can be added to the config.ini file as usual.

### 4. Further documentation
The [documentation](https://usdx.eu/docs/) contains more information on:
* [Command-line parameters](https://usdx.eu/docs/command-line-parameters/)
* [Controls](https://usdx.eu/docs/controls/)
* [Customization](https://usdx.eu/docs/customization/)

### 5. Compiling
The game has an Autotools-based buildsystem and can be compiled by running `./autogen.sh && ./configure [--enable-debug] && make`. The executable will be `game/ultrastardx[.exe]`.

For extended information, dependencies, OS-specific notes and configure flags, see [COMPILING.md](COMPILING.md).

### 6. Making a release
See [RELEASING.md](RELEASING.md).
