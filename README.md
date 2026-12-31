# Live Data

A mod for **Alchemy Factory** that tells other programs what you own while you play. It is made for the Overlay for Alchemy Factory: with this mod the overlay counts your materials as they are now, and without it, as they were in your last save.

Requires [AF Mod Loader](https://github.com/danipr25/af-modloader) and [AF Mod Loader API](https://github.com/danipr25/af-modloader-api) 0.1.4 or newer (0.1.x).

Unofficial fan project. Alchemy Factory belongs to its developers. Status: version 0.1.0. See the [changelog](CHANGELOG.md).

## Install

1. Install AF Mod Loader and AF Mod Loader API.
2. Close the game.
3. Download `af-live-data-<version>.zip` from [Releases](https://github.com/danipr25/af-live-data/releases).
4. Extract it into UE4SS's `Mods` folder, `<game>\AlchemyFactory\Binaries\Win64\ue4ss\Mods` (the installer's **Open Mods folder** button opens it), so you get `ue4ss\Mods\af-live-data\mod.json`. Do not add an `enabled.txt`: AF Mod Loader starts the mod.

AF Mod Loader 0.1.4 and older only look in `<game>\mods`: update it first.

The mod shows nothing in the game. Its numbers appear in the overlay, which is a separate program: without it, or another program that reads the file, the mod does nothing for you.

To update, delete the old `af-live-data` folder first (in `ue4ss\Mods`, or in `<game>\mods` if you installed it there), then extract the new zip. To remove the mod, delete that folder.

Every release lists the SHA-256 of its files in `SHA256SUMS.txt`, and GitHub Actions builds the files and attests them. To check a download, run `Get-FileHash -Algorithm SHA256 <file>` and compare, or use the [GitHub CLI](https://cli.github.com/):

```
gh attestation verify <file> --repo danipr25/af-live-data --signer-workflow danipr25/af-live-data/.github/workflows/release.yml
```

## What it does

About once a second it writes one small file, `<game>\AlchemyFactory\Binaries\Win64\ue4ss\Mods\.data\af-live-data.json`, with:

- the world you are in, and its day and time,
- what you carry and what is in your storage containers,
- what was produced, sold, restocked and dispatched today,
- the last blueprint you took in hand.

The file is replaced every time, so it does not grow. [docs/format.md](docs/format.md) describes it.

## What it changes in the game

Nothing. It only reads: it does not touch your items, your buildings or your save, and you can remove it at any time. It makes no network connections, and the file has no Steam ID and no player name.

It writes no numbers in multiplayer, because that has not been checked yet.

## Development

From the repository root:

| Command | What it does |
|---|---|
| `lua scripts/check.lua` | Formatting, lint and tests |
| `lua scripts/check.lua --fix` | Same, but applies formatting |
| `lua tests/run.lua` | Tests only |
| `lua scripts/dev-install.lua` | Copies the mod into a game that already has AF Mod Loader and the API |
| `lua scripts/package.lua` | Builds `dist\af-live-data-<version>.zip` |

The game facts it relies on are in [docs/game-data.md](docs/game-data.md).

## License

MIT. See [LICENSE](LICENSE).
