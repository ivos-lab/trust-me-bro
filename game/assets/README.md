# Assets

Raw images, audio and fonts that Godot imports. Every asset gets from its maker into the game by the rules on this page. [`STYLE.md`](STYLE.md) says how it should look, and the `make-asset` skill walks you through making one. Run it before you draw or write a prompt: type `/make-asset`, or `$make-asset` in Codex.

Scenes, scripts and `.tres` resources live in the folder that owns them under [`game/`](../README.md). For example, a font file belongs here, and the Theme that uses it belongs under `ui/`.

## Add an asset

1. Check the size and format in the table below.
2. Name the file in `snake_case`. If it is a stand-in image or font, start the name with `placeholder_`. A sound gets its final name from the start.
3. Put it in the right folder. Images go in a subfolder for their feature, such as `textures/lobby/`. Sounds go straight into `audio/sfx/` or `audio/ui/`, and the file name is the name scenes play.
4. Open the project in Godot so it imports the file, then set the import settings below.
5. Commit the file and its `.import` file together.

## Folders

```text
assets/
├── audio/
│   ├── sfx/              Sounds from the town and the match
│   └── ui/               Sounds from buttons and menus
├── fonts/                Font files and their licences
├── textures/
│   ├── characters/       Lizards and their parts
│   ├── lobby/            Lobby pictures
│   ├── map/              Town map pieces
│   ├── ui/
│   │   ├── icons/        Icons any screen can use
│   │   └── theme/        Button, card, panel and bar shapes for the Theme
│   └── workstations/     One folder per place, such as pisonet/
└── STYLE.md              Colours, letters, shapes and records
```

Make a folder when its first file arrives. Keep `fonts/`, `audio/sfx/` and `audio/ui/` flat.

`mock_assets/` holds early test art. Put new files in the folders above.

## Sizes and formats

| Asset | Format | Rule |
|---|---|---|
| Screens and UI | PNG or SVG | Draw for a 1280 x 720 landscape screen. Longer phones show more at the sides, so make backgrounds wider than 1280 px. |
| Any image | PNG | At most 2048 x 2048 px, sprite sheets included. Cut a larger picture into pieces. |
| Character | PNG sprite sheet | 8 frames per animation. Every frame is the same size, with the feet on the same line. |
| Sound effect | WAV | One sound per file. |
| Music | Ogg Vorbis | Trim the file so that it loops cleanly. |
| Font | TTF or OTF | Open Font License (OFL) or Apache 2.0 only. Keep the licence file beside the font. |

The art is smooth, not pixel art.

A button or anything else a player taps is at least 96 x 96 px on the 1280 x 720 screen. The picture can be smaller than the area that reacts to the tap.

Keep layered source files, such as PSDs, out of this repository. Commit only the exported files the game uses.

## Import settings

Select the file in Godot, change the settings in the Import dock, then press **Reimport**.

| Asset | Setting |
|---|---|
| Images | Compress mode **Lossless**. Godot's VRAM Compressed mode is for 3D. |
| Images the game shows much smaller than the file | Turn on **Mipmaps > Generate**, and set the node's texture filter to **Linear Mipmap**. |
| Other images | Mipmaps off. The node keeps the project's texture filter, which is **Linear**. |
| SVG | Raise **SVG > Scale** until the imported picture is at least as big as the game shows it. Godot turns an SVG into pixels when it imports it, so a small one looks soft. |
| Sound effects | Loop mode **Disabled**, unless the sound repeats. |
| Music | **Loop** on. |

Never pick the **Nearest** filter. It is for pixel art, and it makes our smooth edges jagged.

A PNG's file size says little about the memory it uses. A 2048 x 2048 image takes about 16 MB on the phone, however small the file is.

## Placeholders

A `placeholder_` file is a stand-in for an image or a font that is still being made. When the final file arrives, add it under its own name, point the scenes at it, then delete the placeholder.

Sounds never use the prefix, because scenes play a sound by its file name. Give a stand-in sound its final name, and say in the pull request that it is a stand-in. When the real one arrives, replace the file and keep the name.

Rename and move files inside the Godot editor, so scenes keep pointing at them.
