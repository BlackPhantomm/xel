# xel_loading

A loading screen while players join: a clip and a song in a loop, with pause, mute and volume, until the player
presses Enter once the game is ready. Needs `xel_core`, and FasterMP build 195 with its browser pages.

Put your clip and song in `media/` and list them in `resource.toml`: the documentation says how to make them fit the
6 MiB a resource may send. Settings are in `config.luau`.
[Documentation](../../docs/addons/xel_loading.md)
