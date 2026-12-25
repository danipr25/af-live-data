# The file

`<game>\mods\.data\af-live-data.json`, one JSON object, UTF-8. It is written aside, the old one is removed and the new one takes its name: a reader finds the whole file or, for an instant, none. Never half of it.

| Field | What it is |
|---|---|
| `schema` | `1`. It changes when a reader made for the old format would misread the new one |
| `mod` | Version of the mod |
| `session` | A number that differs every time the game starts |
| `state` | See below |

`state` is one of:

| State | Meaning | Written |
|---|---|---|
| `menu` | No world is open | Once |
| `loading` | A world was just opened: its containers are not all counted yet | Once |
| `playing` | The file has the numbers below | About once a second |
| `multiplayer` | There are other players: no numbers | Once |
| `unreadable` | Something could not be read, as after a game update: no numbers | Once |

Only with `playing`:

| Field | What it is |
|---|---|
| `written` | Unix time in seconds. If it is not recent, the game closed or stopped: do not call the numbers live |
| `world` | Name of the world's folder in `SaveGames` |
| `days` | Finished days. The game shows one more |
| `seconds` | Seconds into the current day |
| `carried` | The player's inventory: internal item id to its stacks, as size to how many. `{"Stone":{"50":3,"12":1}}` is 162 stones |
| `stored` | The same, in the storage containers. They are counted in turns, so it can be a couple of seconds behind |
| `today` | Internal item id to `{ produced, sold, restocked, dispatched }` |
| `picked` | Absent until the player takes a blueprint in hand. `{ count, folder, name, workshop }`: `count` goes up with every pick of the session, `name` is the file's name and `folder` its folder below `Saved\Blueprints` |

Raw materials and relics are counted in uses, as in the save, not in units. That is why the stacks are not added up: two that hold half a unit each are not a unit. An empty table may be written as `[]`.
