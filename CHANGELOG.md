# Changelog

All notable changes to Live Data. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow [Semantic Versioning](https://semver.org/). While the version is 0.x, a minor version may change how the mod behaves and says how here.

## [0.1.0] - 2026-12-31

- First version: writes what the player carries and stores, the time, today's counters and the last blueprint taken in hand to `ue4ss\Mods\.data\af-live-data.json`, about once a second. Read only. With AF Mod Loader 0.1.4 or older the file is in `<game>\mods\.data`.
- If UE4SS starts the mod by itself (an `enabled.txt` or a line in `mods.txt`), it says in the log what to delete.
