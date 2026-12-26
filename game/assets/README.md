# Assets

Raw images, audio and fonts that Godot imports. Every asset gets from its maker into the game by the rules on this page. [`STYLE.md`](STYLE.md) says how it should look, and the `make-asset` skill walks you through making one. Run it before you draw or write a prompt: type `/make-asset`, or `$make-asset` in Codex.

Scenes, scripts and `.tres` resources live in the folder that owns them under [`game/`](../README.md). For example, a font file belongs here, and the Theme that uses it belongs under `ui/`.

## Add an asset

1. Check the size and format in the table below, and the rules under [Keep it light](#keep-it-light).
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
| Screens and UI | PNG or SVG | Draw for a 1280 x 720 landscape screen. Longer phones show more at the sides, so make backgrounds at least 1700 px wide. |
| Any image | PNG | At most 2048 x 2048 px, sprite sheets included. Cut a larger picture into pieces. |
| Character | PNG sprite sheet | 8 frames per animation. Every frame is the same size, with the feet on the same line. |
| Sound effect | WAV | One sound per file, short and mono. |
| Music | Ogg Vorbis | Trim the file so that it loops cleanly. |
| Font | TTF or OTF | Open Font License (OFL) only. Keep the licence file beside the font. |

The art is smooth, not pixel art.

A button or anything else a player taps is at least 96 x 96 px on the 1280 x 720 screen. The picture can be smaller than the area that reacts to the tap.

Keep layered source files, such as PSDs, out of this repository. Commit only the exported files the game uses.

## Keep it light

Our players use cheap phones, and a picture's memory is what fills them up. A picture takes `width x height x 4` bytes on the phone, however small its file is, so a 2048 x 2048 one takes 16 MB. Mipmaps add a third.

- **Export at the size it shows.** Go up to 1.5 times its size on the 1280 x 720 screen, or 2 times if the game zooms in on it. A button shown at 200 px is a 300 px picture.
- **Flatten what stays together.** Give a part its own picture only if it moves, changes, or a player walks behind it. A ship on which players stand is two pictures: the part behind them and the part in front.
- **Crop the empty space** around every picture. Frames of one animation keep the same size as each other.
- **Flip in Godot.** Draw one side of a character or prop, and use `flip_h` for the other. Use one file for a thing that appears in two places.
- **Loop in 8 to 12 frames.** For water and other repeating patterns, try one still picture with a small shader first. Use at most one full-screen shader at a time.
- **Stay near 50 MB for all the pictures one screen loads.** The town map is the exception. Put the total in the pull request when you add a screen's art.
- **Keep each file under about 2 MB.**

The 50 MB and 2 MB are starting points. Change them here once we have measured a real phone.

The **Picture Sizes** check looks at the pictures a pull request adds or changes. It fails a PNG over 2048 px, warns about heavy files and exact copies among them, and lists the memory they need. It cannot see layers to flatten, empty space, mirrored copies or the size on screen, so look for those yourself.

## Import settings

Select the file in Godot, change the settings in the Import dock, then press **Reimport**.

| Asset | Setting |
|---|---|
| Images | Compress mode **Lossless**. If the town runs a phone out of memory, try **VRAM Compressed** with **High Quality** on the ground pieces first, and compare them on that phone. |
| Images the game shows much smaller than the file | Turn on **Mipmaps > Generate**, and set the node's texture filter to **Linear Mipmap**. |
| Other images | Mipmaps off. The node keeps the project's texture filter, which is **Linear**. |
| SVG | Raise **SVG > Scale** until the imported picture is at least as big as the game shows it. Godot turns an SVG into pixels when it imports it, so a small one looks soft. |
| Sound effects | **Force > Mono** on. Loop mode **Disabled**, unless the sound repeats. |
| Music | **Loop** on. |

Never pick the **Nearest** filter. It is for pixel art, and it makes our smooth edges jagged.

## Placeholders

A `placeholder_` file is a stand-in for an image or a font that is still being made. When the final file arrives, add it under its own name, point the scenes at it, then delete the placeholder.

Sounds never use the prefix, because scenes play a sound by its file name. Give a stand-in sound its final name, and say in the pull request that it is a stand-in. When the real one arrives, replace the file and keep the name.

Rename and move files inside the Godot editor, so scenes keep pointing at them.
