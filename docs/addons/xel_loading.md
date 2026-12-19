# xel_loading

A loading screen while players join. As it comes: a big XEL logo, gone by itself once the game is ready. With your own
clip and song: the clip over the whole screen and the song, in a loop, and each player goes in when they choose.

It needs FasterMP build 195 with its browser pages (WebView2), and `xel_core`.

## What players see

- The logo in the middle, XEL's or yours, over the clip if there is one. With a song, it stands in a circle with the
  waves of the song around it, and moves to the bass; they rest while the song is paused or muted. Alone, without a clip or a song, it goes by itself a moment after
  the game is ready: there is nothing to stay for.
- The clip, without its own sound, in a loop, and the song, in a loop.
- Bottom left: **Loading**, then **Ready** and **Enter →** once the game is ready: the character list in its scene, or
  the character where they play.
- Bottom right: pause and play (the clip and the song), mute, and the song's volume.
- With a clip or a song, the screen stays until they press **Enter →**, so anyone can watch the whole clip.
- Then they go in, in one shot: film bars close in, the clip dissolves into the world seen from above, and the camera
  comes down to their character while the music drifts off and the street's own sounds rise. The list of characters
  shows once the camera is there. Pressing Enter again skips the rest of it.
- Keys: Space pauses, M mutes, the arrows change the volume, Enter or Escape goes in once ready.
- Their volume and mute are kept for their next visit to the server.
- With `countdown` above 0, it goes by itself that many seconds after the game is ready, and a fourth button, **keep
  watching** (the K key), keeps it on.
- If the game won't let a page start sound by itself, **Click for sound** shows: one click starts the song.

It shows once a visit: not after a `/logout`, nor when the resource is started again in the middle of play. While it
shows, it has the mouse; `xel_core` takes it back for the character list the moment it goes.

## Your clip and song

FasterMP sends players at most 6 MiB for a resource, and counts a video or a song a third more than its file: the clip
and the song together must stay under about 4.4 MB. Make them fit with [ffmpeg](https://ffmpeg.org):

```text
ffmpeg -i song.mp3 -c:a libopus -b:a 96k media/song.ogg
ffmpeg -i clip.mp4 -vf scale=960:-2 -an -c:v libvpx-vp9 -b:v 270k -pass 1 -f null NUL
ffmpeg -i clip.mp4 -vf scale=960:-2 -an -c:v libvpx-vp9 -b:v 270k -pass 2 media/clip.webm
```

The video's rate is what is left divided by the clip's length: for a song of 1.9 MB, about 2.5 MB of clip, so 270k
for 75 seconds. Then put both in `resources/xel_loading/media/`, add them to `files` in `resource.toml`, and name them in
`config.luau`:

```toml
files = ["ui/index.html", "ui/loading.css", "ui/loading.js", "ui/waves.js", "ui/logo.svg", "media/clip.webm", "media/song.ogg"]
```

```lua
Config.video = "media/clip.webm"
Config.music = "media/song.ogg"
```

Pages play `.webm` and `.mp4` clips (VP9 is the safe choice) and `.ogg`, `.mp3` and `.wav` songs. Without a clip,
the logo stays; without a song, there is no mute or volume.

Your own logo goes the same way: a picture in `media/` (`.svg`, `.png`, `.webp`), listed in `files`, and named in
`config.luau`: `logo = "media/logo.png"`. With `logo = ""`, and no clip or song, there is no loading screen.

Choose what shows with `show`:

```lua
Config.show = "both" -- the logo over the clip
Config.show = "clip" -- the clip alone
Config.show = "logo" -- the logo alone, with the song if there is one
Config.waves = false -- the logo as it is, without the circle and the waves of the song
```

With `"logo"`, players still download the clip: take it out of `files`, or stop its parts, if you don't use it.

Only send what you have the right to send: every player who joins gets the files.

## A clip of better quality, in parts

A clip of good quality is much bigger than one resource may send. Cut in parts, each part is a resource of its own,
`xel_loading_clip_1`, `_2` and on, with nearly 6 MiB of clip, and `xel_loading` plays them one after the other: each
part starts at the moment, by the clock, the one before ends, so the seams don't show. Players download every part
the first time they join; after that, their game keeps them.

Make the clip with a keyframe every two seconds, without sound, then cut it with the tool:

```text
ffmpeg -i clip.mp4 -vf scale=1920:-2 -an -c:v libvpx-vp9 -b:v 3200k -g 60 -pass 1 -f null NUL
ffmpeg -i clip.mp4 -vf scale=1920:-2 -an -c:v libvpx-vp9 -b:v 3200k -g 60 -pass 2 clip.webm
node tools/loading-clip.mjs clip.webm path/to/server/resources
```

At 1920 wide and 3200k, a clip takes a part every 11 seconds or so. The tool makes as few parts as may be, each as big
as it may be, replaces those it made before and takes away the ones no longer needed. A folder of the same name that it
didn't make stops it before it changes anything. `FFPROBE` and `FFMPEG` name the
programs if they aren't on the path. Leave `video = ""` in `config.luau`: with parts, the page's own clip isn't used.

## Configuration

`resources/xel_loading/config.luau`. After a change: `restart xel_loading`; players see it the next time they join.

| Setting | Type | Default | What it does |
|---|---|---|---|
| `locale` | string | `nil` | `nil`: the language of `xel_core`. Or one of `Config.text` |
| `logo` | string | `"ui/logo.svg"` | The picture in the middle, a file of the resource. `""`: none |
| `show` | string | `"both"` | `"logo"`: the logo, without the clip. `"clip"`: the clip, without the logo. `"both"`: the logo over the clip |
| `waves` | boolean | `true` | With a song: the logo in a circle, with the waves of the song around it. `false`: the logo as it is |
| `video` | string | `""` | The clip, a file of the resource: `"media/clip.webm"`. `""`: none, or one in parts |
| `music` | string | `""` | The song: `"media/song.ogg"`. `""`: none |
| `buttons` | boolean | `true` | Pause, mute and volume, bottom right. `false`: none; the keys still work |
| `accent` | string | `nil` | The colour of the dot, the word Enter and the waves, `"#rrggbb"`. `nil`: the server's, from `xel_core` |
| `background` | list | `{ "#343765", "#2b2d52", "#15162b" }` | Behind the logo where no clip plays, from the middle to the edges: one to three colours |
| `logoSize` | number | `1` | How big the logo is, 0.2 to 3 |
| `circleSize` | number | `1` | How big the circle is, with the logo in it, 0.4 to 2 |
| `circleColour` | string | `"#15162b"` | Inside the circle, behind the logo |
| `waveColours` | list | `nil` | Four colours, from the outside to the inside. `nil`: made from the accent |
| `waveHeight` | number | `1` | How far the waves reach, 0 to 3 |
| `pulse` | number | `1` | How much the logo moves to the bass, from 0, still, to 3 |
| `fit` | string | `"cover"` | `"cover"`: the clip fills the screen, its edges cut. `"contain"`: all of it, with bars |
| `dim` | number | `0.2` | How much darker the clip is, from 0 to 1 |
| `volume` | number | `0.5` | Of the song, from 0 to 1, until a player chooses their own |
| `quiet` | number | `300` | Metres above the street the camera waits while the screen shows, so that the game's people and cars aren't heard under the song. `0`: they are |
| `arrive` | number | `5` | Seconds from **Enter →** to the game, in that one shot, 10 at most. `0`: a short fade |
| `bars` | boolean | `true` | Film bars at the top and the bottom on the way in |
| `alone` | number | `1.5` | Seconds the logo stays after the game is ready when there is no clip and no song, 0 to 60 |
| `countdown` | number | `0` | With a clip or a song. `0`: the screen stays until they press Enter. More: it goes by itself that many seconds after the game is ready, unless they keep watching |
| `most` | number | `120` | Seconds at most before **Enter** shows, even if the game hasn't said it is ready |
| `Config.text` | table | | The words in the corner and the buttons' tooltips, by language |

## Good to know

- The screen is a page pinned over every other, with the mouse while it shows. `xel_core` leaves it the mouse as long
  as it says it is up, every half second, and answers whether the game is ready: `call("xel_core", "loadingScreen", up, quiet, arrive)`.
- No script can mute the game. Instead, the camera waits `quiet` metres up while nobody sees through it, too far from
  the street to hear it, and comes back down as the screen fades. The world stays loaded: the game loads it around the
  player, not the camera.
- The first time a player joins, their game downloads the resource before anything shows; after that it is kept.
- With parts, a part that is still downloading joins the sequence when it is there; until then, the parts before it
  play round.
- Parts are told every half second that they are still wanted; told nothing for four seconds, they go.
- A page that never loads (no WebView2) holds nothing: after 20 seconds the core has the mouse as usual.
- A page that breaks later doesn't either. No script sees a key while a page has them, so the page is asked twice a
  second if it is still there. After 10 seconds without an answer, or a way in that doesn't end, the screen goes by
  itself.
