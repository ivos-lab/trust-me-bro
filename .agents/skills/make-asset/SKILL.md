---
name: make-asset
description: Make or change a picture for the game (icon, button, background, prop, scene), or check a prompt someone wrote for an image tool, so it matches everyone else's. Use when the person asks for art, UI pictures, SVGs or an image prompt.
---

# Make an asset

The person decides what it is. `game/assets/STYLE.md` decides the few things that must match. Your job is to find out what they need, choose how to make it, and check the result.

## 1. Align

This is the most important step. Everything after it copies whatever you got wrong here. Make no finished art until the person says yes to the **alignment note**.

**Read first**, so you only ask what nobody has written down. Open each of these that exists:

- The Linear issue, its comments, the documents it links to, and the other issues about the same place or screen. If you cannot open Linear, ask the person to paste the issue.
- `game/assets/STYLE.md`, `game/assets/README.md` and `GLOSSARY.md`.
- The same kind of thing already made, in `game/` and on the open branches (`git branch -r`). Look at how it looks on screen as well as its code.
- Notes and sketches outside the repository. Ask the person once whether there are any.

**Look at other games** when the play or the layout is new to our game. Skip this when `game/` already has the same kind of thing, and for an icon that joins a set.

- Find three games that show a thing like this or ask for the same move, at least one of them from outside party games. Open a real screenshot or video frame of each. A game you only remember does not count.
- Give the person each link with the one thing it does well: what fills the screen, how it asks for the move, or which small parts make it feel real. They pick what to borrow.
- Borrow layout, play and small details. The paint is already settled in `STYLE.md`, so other games do not change it. Keep their pictures out of the repository and out of the prompt.

**Fill in the note.** The same note fits any asset, from an icon to a whole scene. Leave out a line that cannot matter: an icon may need only Job, Pieces, Size, Look and Match. End each line with where the answer came from: the issue or file, "you said", or **"my guess"**.

- **Job:** where the player sees it, what they are doing then, and what it must tell them.
- **Play:** for anything they touch, each move in order, how the screen asks for that move, and what changes after it.
- **View:** straight from the front, from above, or at an angle. How close it is, and whether the view moves. If it moves, the picture covers everything it passes.
- **Pieces:** everything that moves, changes or gets tapped. Each one is its own picture. List its states too, such as on, off and broken.
- **Around it:** what the game draws over it, such as words and buttons, and what moves in front of it or behind it. Say where. The art stays calm under words.
- **Size:** width x height in the game, and the screen it sits on.
- **Needs:** what the game breaks without, at most two things. "The player can tell it is broken" is a need. "It is blue" is a choice, so leave it free.
- **Free:** everything else. Ask the person for their idea first, and build that one. For a workstation, also read "Records and workstations" in `STYLE.md`.
- **Look:** the row it follows under "Looks" in `STYLE.md`. If that kind of picture has no row, or no sample yet, follow [`settle-a-look.md`](settle-a-look.md) before you make anything else.
- **Borrowed:** the idea the person picked, and the game it comes from.
- **Match:** two finished assets it sits beside.

**Ask.** Every "my guess", and every place where two sources disagree, becomes a question. Send them together, at most four, each with the answer you suggest. Show play as plain grey screens and a view as a rough sketch, because a person spots a wrong picture faster than a wrong sentence. If something big is still open, such as what the player does there, draw two or three options first.

If the person brings a prompt, turn it into this note and keep their idea and their words. Point out anything that breaks `STYLE.md`.

Done when no line says "my guess", the look has a sample, and the person has said yes to the whole note. If they are away, stop at the sketches.

## 2. Choose the route

Split a mixed asset into parts first: words in Godot, frames in SVG, lizards and the logo from the original drawings, a painted scene behind them. Then take the first row that fits each part. Tell the person which route you chose and why, in one sentence. If they asked for a different one, say what it would cost them, then let them decide.

| The asset | Route |
|---|---|
| Words, numbers, bars, buttons and panels | Build it in **Godot** with the shared Theme. If the Theme lacks a shape, add one there, not on one screen |
| Something already in our art, at the size it was drawn | **Cut it out** of the original file |
| A close-up, such as a minigame, or any painted scene | **Image tool**, with the guide and the sample |
| One object from our art that must be bigger, changed or in several states | **Redraw** it as an SVG |
| Icons, frames, and anything else with an exact size or several states | **SVG** |

- **Size decides a lot.** An image tool gives a fixed number of pixels in a few shapes, and editing one part can change the rest. An SVG exports at any size, and you can change one shape or colour alone. If the person has no image tool, finish the guide as an SVG in the same look.
- **Motion:** if a piece only slides, shakes, turns, grows or fades, make one still picture and move it in Godot. Draw frames only when its shape changes, within the loop limit in `game/assets/README.md`.
- Switch to SVG if an image tool gets the size, count or alignment wrong twice.
- Switch to the image tool if an SVG needs a third round to stop looking stiff.

## 3. Agree on the layout

Settle where everything goes before any painting. Draw it from the View line in the note. The style block never changes.

**Image tool: make the guide.** The **guide** is a simple colour picture of the scene, and you make it for the person:

1. Start from our own art. If the thing or place is on the town map, find it there. If the map is not in the repository, ask the person for a picture of that spot. For something new, sketch it with the colours in `STYLE.md`.
2. Redraw it as an SVG, at the View in the note. Draw real objects in the map's colours, because plain boxes come back as coloured boxes. Put in every object the scene has, including small ones that show people use it. Leave the spots in the "Around it" line empty, with room to spare, because the tool often draws things bigger. Keep the shapes rough: the tool draws them fresh.
3. Export it as a PNG at the shape of the final picture, look at it, and show the person. Say which objects you added.
4. Move, swap or remove things until they say yes. If they have no layout in mind, show two or three guides.

**SVG: sketch first.** The **sketch** is a plain grey SVG at the final size: boxes for the big things, one mark for the light, and empty areas labelled "words go here". If the game has nothing like it, draw three sketches that differ in layout, using what the person borrowed.

**Redraw:** the original drawing is the sketch. Agree on what changes, such as "closer, with a bigger screen".

Done when the person picks one.

## 4. Make it

- **SVG:** add style to the sketch itself. Use the colours in `STYLE.md`, plus lighter and darker tones of them. Turn text into shapes or leave it out. Avoid filters, masks and embedded images. Show each state side by side.
- **Image tool:** give the person three things: the guide, the sample from the Look line, and the prompt from [`image-tools.md`](image-tools.md). They pick a picture. Change one thing at a time with the edit prompt, and get each state in the note the same way. Then cut out the pieces yourself, as "Pieces" in that file says. If players tap something, read where it ended up and put the tap area there.
- **Redraw:** open the original at 4 to 8 times its size. Read positions and colours from its pixels, then write each part as its own clean shape, back to front: wall, desk, monitor, keys. Compare the two side by side until they match. Only then make the changes, on a copy. Automatic tracing leaves gaps and bent lines, so draw the shapes yourself. Rough paint, such as an old wall, loses its texture this way: cut that out or use the image tool.
- **Lizard:** use the drawn frames. For a new pose, redraw from the closest frame and check it beside the others.

Make things that belong together in one go, on one sheet.

## 5. Check it

Put the asset on its real screen at its real size, beside its two matches, and look at the picture. If that screen does not exist yet, use the closest finished one. Answer each with yes or no:

1. Does it have life? Name one detail you like that the note did not ask for. If you cannot, ask for more polish, or put a better idea in the guide.
2. Does it match every line of the alignment note, the View and the Pieces first?
3. Side by side with the town map and its two matches, does it have the same flatness and light? More shading than the map is a no.
4. Can you tell what it is in one second at phone size?
5. Is it free of painted words, and of any hint about a role?
6. Does the file meet the size and format in `README.md`, and every rule under "Keep it light" there? Work out the memory and say the number.
7. For a record: can you read the place name and what it says first, alone and beside a second record? Does a fake one look the same apart from its clue?

Fix every no.

**When the person says it is bad,** say in one line what you think is wrong and ask if that is it. Then change that one thing, and tell them if you had to change anything else. Layout and paint are separate: when the layout is wrong, the style block stays as it is. When the paint is wrong, go to [`settle-a-look.md`](settle-a-look.md) instead of writing another prompt. After two rounds that miss, stop making pictures and go back to step 1: the note is wrong or has a hole in it.

## 6. Save it

- Start the file name with `placeholder_` only if you plan to replace it.
- Import it and set the options under "Import settings" in `game/assets/README.md` yourself: edit the `.import` file, then run the import command from `AGENTS.md`. The texture filter is on the node instead: Linear, or Linear Mipmap if the picture has mipmaps. Tell the person which options you changed and why.
- Give the person the alignment note, the prompt and the versions they turned down to keep with the layered source files, outside this repository.

Done when the checks are yes, the person has seen it on the real screen, and the import settings match `README.md`.
