# Image tools

The person attaches two pictures and pastes one prompt. You prepare all three:

1. **The guide**, for what goes where.
2. **The sample** of the look, for the paint. A close-up uses `looks/close-up.png`. A picture seen from the town's angle uses a crop of the town map.

On the Pisonet, four descriptions in words did not settle the paint. The sample did it in one try, sent after the guide in the same chat. Sending both at the start is new. If objects from the sample turn up in the scene, start a new chat, send only the guide, and send the sample with the next message.

## The prompt

1. **The style block** from `STYLE.md`, word for word. It holds the light, the finish and what each attached picture is for.
2. **"This scene":** two to five sentences. Start with the View line from the alignment note, such as "Seen straight from the front, with every edge level." Then name the place, what the game needs, the brightest spot, and three to six small parts worth looking at, such as a hinge, torn tape or a cable.
3. **The shape,** such as "Landscape, 16:9. One picture." Take it from the Size line in the note.

Start a new chat for each scene. Words such as cozy, golden light and lived-in pull the tool toward its own glossy look. Words such as simple and plain make it leave surfaces empty. "Keep every size and place" makes it trace the guide.

If it still traces, ask in the same chat: "You copied the sketch. Keep the viewpoint, and redesign each object."

## The edit prompt

Use it once the person has picked a picture. Now be exact: "Change only this: ... Keep everything else the same."

Say what you want to see. "Blank signs" works better than "no text", because naming a thing can make it appear.

## States

Use this when the picture has a second state, such as full and empty, or open and closed.

Get a yes on the fullest state first. In the same chat, ask for each other state with the edit prompt: "Change only this: take every bottle off the shelves. Keep everything else the same."

The tool may still shift other things a little. So lay the new picture over the first one, cut out only the part that should change, and use the first picture for the rest.

Nobody has tried this with an image tool yet.

## Pieces

Skip this if nothing in the picture moves, changes or gets tapped. A thing that only shows words or a page stays in the background, because the game draws over it.

Get a yes on the whole scene first. It sets the look. Then:

1. **Cut each piece out of the scene.** Flat paint has clean edges, so the piece keeps its exact paint and place.
2. **Rebuild what was behind it** from the paint around the gap. Leave the piece's shadow, and anything fixed behind it, on the background.
3. **Put the pieces back** where they were and compare with the scene. Then shift and tilt each piece as far as the game will, and look for gaps.

Ask the image tool instead when the game shows a piece much bigger than it is in the scene, or when what is behind it is too busy to rebuild. In the same chat:

- The piece: "Draw only [the piece] from this picture, [the View line], filling the frame, on a plain bright green background with no shadow on it. Keep its colours, paint and wear." Use bright pink if the piece has green in it.
- The rest: "Draw the same picture without [the pieces] and their shadows. Show [what is behind them], finished. Keep everything else the same."

We have cut pieces once, for the Pisonet, and it worked. Nobody has tried the two prompts yet.

A lizard or the logo is a piece too. Leave its spot empty and place the original drawing there.

## What changes per tool

| Tool | Write it like this | Size |
|---|---|---|
| ChatGPT / GPT Image | Say what each attached picture is for. For an edit, say "change only X" and repeat what must stay. | Usual sizes are 1024 x 1024, 1536 x 1024 and 1024 x 1536. Newer models also take a custom size in steps of 16, up to three times as wide as tall. |
| Gemini / Nano Banana | Say what each attached picture is for. | You choose a shape from a list, then 1K, 2K or 4K. For 1600 x 720 choose 21:9 and crop the sides. For 1280 x 720 choose 16:9. |
| Midjourney | Not checked: its guide could not be opened. Work is public by default. | About 1456 x 816 for 16:9, larger in HD. |
| Claude | Ask for an SVG and give exact sizes and hex colours. | Any size. |
| Another tool | Same prompt. Add a row here once you know what works. | Check the file you download. |

Ask for a picture larger than you need, then shrink it. Enlarging makes it blurry.

For a see-through background, ask for a transparent PNG, then open the file over a dark colour to check. If the tool draws grey squares, ask for one plain background and cut it out.

## Before you upload

- Attach only our own art. Never attach a picture from another game.
- Use a paid or open plan whose terms let the game ship the result. Free Recraft and free ElevenLabs plans do not.
- Keep names, faces and school details out of every prompt.

Checked 25 December 2026: [OpenAI guide](https://developers.openai.com/api/docs/guides/image-prompting), [OpenAI sizes](https://developers.openai.com/api/reference/resources/images/methods/generate/), [Gemini guide](https://aistudio.google.com/docs/image-generation?generate-content=true), [Midjourney versions](https://docs.midjourney.com/hc/en-us/articles/32199405667853-Version) (search result only).
