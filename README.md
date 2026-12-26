## About this branch: Polish letters

This branch of a [UltraStar Deluxe](https://github.com/UltraStar-Deluxe/USDX) fork contains **only this change**. Everything else is the same as in the original game.

**Based on the original version:** 2026.12.1+dev, development state of 2026-12-25 (commit [`1931780`](https://github.com/UltraStar-Deluxe/USDX/commit/1931780))

[Show the changes compared to the original game](https://github.com/UltraStar-Deluxe/USDX/compare/master...Gacek56:USDX:Polish_letters)

Other branches:

| Branch | Content |
|---|---|
| [`all-mods-included`](https://github.com/Gacek56/USDX/tree/all-mods-included) | **Complete version with all changes** |
| [`file-encoding-tool`](https://github.com/Gacek56/USDX/tree/file-encoding-tool) | Finds song files that are not UTF-8, converts them and restores them from backups |
| [`song-folder-selection`](https://github.com/Gacek56/USDX/tree/song-folder-selection) | Choose a song folder before sing, party and jukebox |

---

# UltraStar Deluxe

[![License](https://img.shields.io/badge/license-GPL--2.0--or--later-blue.svg)](LICENSE)

Official Project Website: https://usdx.eu/

![UltraStar Deluxe Logo](https://github.com/UltraStar-Deluxe/USDX/blob/master/icons/ultrastardx-icon_256.png)


### 1. About
This is a copy (fork) of UltraStar Deluxe, a free and open source karaoke game. The original game and its developers can be found at https://github.com/UltraStar-Deluxe/USDX, the project website is https://usdx.eu/.

This branch adds the missing covers for the letters Ą, Ć, Ę, Ł, Ń, Ó, Ś, Ź and Ż, one set for artists and one for titles. Without them the game shows a default picture for these letters. The covers are based on the existing ones, there is no change of the code.

### 2. Installation
The covers can be added to an installed UltraStar Deluxe, compiling is not necessary:

1. Close the game and make a copy of its `covers` folder.
2. [Download this branch as ZIP file](https://github.com/Gacek56/USDX/archive/refs/heads/Polish_letters.zip) and unpack it.
3. Copy the folder `game/covers` from the ZIP file into the folder of the game and replace the existing files.

If you have changed `covers.ini` yourself, add only the new lines for the Polish letters instead of replacing the file.

The covers are also part of the complete version, see [the installation of `all-mods-included`](https://github.com/Gacek56/USDX/tree/all-mods-included#2-installation).

### 3. Configuration
Only the options that were added by this branch are described here. For all other options see the [original page](https://github.com/UltraStar-Deluxe/USDX#3-configuration).

#### Polish letters
There is no option. The covers are shown in the song selection if tabs are turned on and the songs are sorted by artist or title (*Tools » Options » Game*, or `Tabs=On` and `Sorting=Artist` or `Sorting=Title`).

### 4. Further documentation
See the original page of the UltraStar Deluxe project: https://github.com/UltraStar-Deluxe/USDX#4-further-documentation

### 5. Compiling
The game has an Autotools-based buildsystem and can be compiled by running `./autogen.sh && ./configure [--enable-debug] && make`. The executable will be `game/ultrastardx[.exe]`.

For extended information, dependencies, OS-specific notes and configure flags, see [COMPILING.md](COMPILING.md).

### 6. Making a release
See [RELEASING.md](RELEASING.md).
