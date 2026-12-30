# Style guide

Everything a player sees follows this page. File sizes, folders and names are in [`README.md`](README.md).

## The idea

A sunny, painted town, and cheeky lizards who talk big. The town is calm. The lizards and the words are the loud part.

1. **The town is always there.** Full screens show the map behind them, a little blurred, with a see-through colour laid over it. The colour says what kind of moment it is.
2. **One loud thing per screen.** A big word, a big face or a big fact. Everything else stays quiet.
3. **Paper is for reading.** Anything a player must read sits on cream or white, in dark ink.

| Moment | Colour over the map |
|---|---|
| Walking, checking, title | None |
| Lobby, meeting, vote | Purple `#8066CC` |
| Good for the Citizens | Blue `#70ADFA` |
| Good for the Peddler | Red `#F26B57` |

In Godot, tint the map with Multiply, such as with a `CanvasModulate`, so its details still show.

These skip the town: the loading screen, the yellow burst when the bell rings, and close-ups such as a minigame.

## Colours

| Name | Hex | Use it for |
|---|---|---|
| Paper | `#FFF8E8` | Posts, name tags, words on dark |
| White | `#FFFFFF` | Records made of plain paper or a screen |
| Ink | `#2B1A57` | Words on paper, timer box |
| Yellow | `#FBC93F` | The button to tap, the chosen thing. After a verdict: the post lacks evidence |
| Purple | `#5236A6` | Panels, place names, titles on paper |
| Light purple | `#6B4DC0` | Other buttons, such as Leave |
| Dark purple | `#38237A` | Button strip: the bar behind the buttons at the bottom of the screen |
| Blue | `#2C6FBE` | Citizens' side |
| Red | `#C0392E` | Peddler's side, wrong |
| Green | `#17805A` | Right answer, always with a tick |
| Logo purple | `#5129B5` | Logo, app icon, loading and title only |

- Words reach 4.5:1 contrast against the busiest part of what is behind them.
- Yellow on paper is too faint. Put yellow on purple, dark purple or ink.
- Yellow has two jobs, so "lacks evidence" never looks like a button. It is a flat tag with an icon and the words, with no shadow.
- Before a player answers, no colour hints at whether a post is true, false or lacks evidence. Share, Report and Undecided look the same.
- Colour never works alone. Add a word or an icon, because red and green look alike to some players.

**The town's own colours**, for anything that is a thing and not a button: `#AFB19C` stone, `#786E55` road, `#9BAA40` grass, `#DDE3DC` pale wall, `#547D90` shade, `#3D4E6E` dark roof, `#AD6640` clay, `#CBAA10` mustard.

You may make these lighter or darker, and you may pick a colour from your own building on the map. Keep bright yellow and purple for things a player taps or reads as a sign.

## Letters

| Font | Job | Size on the 1280 x 720 screen |
|---|---|---|
| Lilita One | Big words, titles, buttons, names, timers | 32 to 170 |
| Mona Sans, weight 600 to 700 | Everything a player stops to read | 32 and up. Small notes 28 |

- Nothing goes under 28.
- Capitals are for one or two big words, such as FOOLED!
- The logo is a drawing. Place the logo file, and never type it in a font.

## Shapes

- A button, panel or card is a sheet of paper whose four corners do not quite line up. Its edges are straight. Only a rip is jagged.
- They all live in the shared Godot Theme, so nobody makes their own button for one screen.
- A pressed button loses its shadow and gets darker: yellow becomes `#E0A91F`, light purple becomes `#543AA0`. A button that is off is `#D8CFEE` with `#7B6BA8` words.
- The Check button is the lizard's eye with the word "Check" under it. Too far: shut and dim. Close enough: the sly eye from the logo, with a small pop. While tapping: a squint.
- Tap areas are at least 96 x 96, with 16 between them. A button near the edge of the screen reacts all the way to the edge.
- A big word goes at the top left, Close at the top right, and the main action at the bottom right or in the button strip. Keep all of them inside the middle 1280, and let the background run to 1700.

## Shadows and lines

**Shadow:** anything that lies on top of something else gets one. Every shadow is the same: Ink at 40%, 12 to the right and 15 down, with a crisp edge. Small things, such as a place name or a button inside a panel, use half of that.

| Gets a shadow | No shadow |
|---|---|
| Buttons, panels and the timer | A button that is pressed or off |
| Posts, records and evidence cards | Icons, role icons, words and the logo |
| Lizards: one flat shape under the feet | Parts printed on a card, such as its header or the likes |
| Things in a painted close-up: a flat darker shape, to the lower right | Strips along the edge of the screen |

**Line around the edge:** it depends on what the thing is and what is behind it.

| Line | Where |
|---|---|
| Cream, 6 wide | Purple things on a dark or busy background: panels, the light purple buttons, the timer, place names, trace cards |
| Ink, 4 wide | Paper things: posts, records and check cards. Also panels on a light background |
| None | Yellow buttons, the dark shape behind a screen title, icons, words, lizards, the town and minigame art |

**In the Godot Theme**, buttons, panels and cards use a `StyleBoxTexture`: a small SVG with the uneven corners, the line and the shadow drawn in. Each state that looks different has its own SVG.

- Set the `texture_margin` values so the corners keep their size and only the middle stretches.
- Set the `expand_margin` values so the shadow falls outside the button.
- Make panels and cards at least 220 wide. In a narrower one the uneven corners meet and leave a notch. For a small box, use `HudBox`.
- Plain straight boxes, such as the strip behind the buttons, use a `StyleBoxFlat`. It can slant a whole box but cannot move one corner.

## Motion

**Dart** is a gecko: quick, still, then one small tilt. **Fold** is a pop-up book: up from the bottom edge, in steps. The carried post slides from the left to match its drawer tab, keeping Fold's stepped timing.

| Part | Move | Speed | In `UiMotion` |
|---|---|---|---|
| Button | Dart | 0.2 s. Shrinks to 86%, then tilts once | `press_button()` |
| Card turning over | Dart | 0.86 s. The side changes at 0.25 s | `turn_card_over()` |
| Panel, card, word | Fold | In 0.42 s, out 0.25 s | `fold_in()`, `fold_out()` |
| Post drawer | Slide from and back to the left | In 0.42 s, out 0.25 s | `slide_in_left()`, `slide_out_left()` |
| Screen change | Fold | 0.75 s. The next screen shows at 0.33 s, behind a full cover | `change_screen()` |
| Full screen that already covers the next | Fold | 0.33 s. The next screen is behind it and stays still | `uncover_screen()` |

- Call the shared script, `game/ui/ui_motion.gd`, instead of building a move for one screen. To see every move, run `game/debug/test_scenes/motion_gallery.tscn`.
- Pieces of a panel come in one after another, 0.08 s apart. The whole panel leaves at once.
- A word comes in letter by letter, so give each letter its own `Label`.
- Citizens and the Peddler get the same moves at the same speed. A different one gives the Peddler away.

## The two sides

Each side has one icon: the same cream lizard on a square of its side's colour.

- **Citizens:** open, friendly eyes, on blue.
- **Peddler:** a hat and sly eyes, on red.

Use them on the blue/red bar, the role card and the end screen, always beside the word. The icons are signs, so they get no shadow and never look like buttons.

These keep the Peddler secret:

- No player wears that hat in the town.
- The icon lizard stays cream, so it matches no player's colour.
- Both role cards have the same purple background. Only the icon and the word change, so a neighbour sees no red screen.

## Records and workstations

Each place hands the player its own thing: a taped print, a web page, a neighbour talking. **Whoever owns the workstation designs it.** The ideas in Linear are starting points.

Every record shares two things on screen:

1. **The place name** at the top left: purple, with the icon and name.
2. **What it says** (`body`), in the biggest words. If the record has a `title`, it goes with the body.

Everything else on it is **your own details**: who made it, a time, a web address, a shelf. Add as many as your design needs, as fields in your own record class, and put them where they make sense.

- Words follow the letter sizes above, dark on light.
- The game draws all the words. Buttons use the shared theme.
- A real and a fake record use the same design. Only that place's clue changes, and it sits in the same spot every time.
- The record still reads when it sits beside a second one, at about 490 x 400.

What the record is made of, its shape, the minigame, its sound and how it tears are yours too. A minigame may end by handing over the record. For example, the print you peel off the wall is the print you read.

## Looks

Each kind of picture has one sample to follow.

| Kind of picture | Follow this |
|---|---|
| The town and its buildings | The town map |
| Lizards and the logo | The original drawings |
| Close-ups, such as minigames and props | `.agents/skills/make-asset/looks/close-up.png` |
| Buttons, panels and the post card | "Colours", "Letters", "Shapes" and "Shadows and lines" above |
| Records | Whoever owns the workstation designs it |

If your kind of picture is not here, settle its look first. The `make-asset` skill has the steps.

## Pictures

- Start from the art we have. If the thing is already on the map or a lizard, copy its shapes and colours.
- Big simple shapes. Two or three flat tones each, with a crisp border between them.
- Edges a little dry, like gouache. No black outlines in the town or in close-ups.
- A close-up has the same flat paint as the town, so moving into it feels smooth. Because it is closer, it gets more parts, such as screws, tape and wires. It does not get more shading.
- Light comes from the upper left.
- Lizards have no outline around them. One flat shadow under the feet sets them on the ground.
- One or two small signs of people, such as a taped poster or a snack. Leave the rest plain, so the main thing stands out.
- The town is seen from the front and above. A close-up that players touch or read is seen straight from the front, so taps, words and moving pieces line up. Any other close-up can use any angle.

## Style block

For scenes and props painted in an image tool. Attach two pictures: the guide first, then the sample for your kind of picture from "Looks". Paste this text **unchanged**, then add your own "This scene" lines under it. If the text needs a fix, change it here so everyone gets the same one. One exception: when a scene has another light, such as a brownout, change only the sentence about daylight.

```text
Two pictures are attached. The first is a rough layout sketch for a scene in our game. Use it to learn what is in the scene, roughly where things go, and which colours belong to what. The second shows the finish we want. Match how flat its paint is and how much detail it has, and leave its objects out.

Draw the scene fresh, as a skilled background artist would. Do not trace the sketch or paint over it.

The sketch is flat and its sizes are off, so fix that. Choose believable sizes. Keep the viewpoint that the scene lines give. Let things overlap, lean and rest on each other the way they do in real life. Redesign each object so it looks right and has some character. You may add a few small things that belong there, as long as the main thing still stands out.

Paint every surface in two or three flat tones with hard edges between them. Make each shadow one flat, darker shape. Shiny metal gets one or two plain light bands, and wood gets a few short grain marks. Keep the edges slightly uneven, like poster paint, with no outlines.

Put the detail in the things themselves: small parts that belong on the object, such as screws, hinges, tape, wires, vents, dents and chipped paint.

Light is plain daylight from the upper left. Keep the colours as calm as in the sketch. Signs, screens and paper stay blank.
```

The colour list above is for SVGs and for checking a finished picture. Leave the hex codes out of the prompt.

## What always holds

- **Pictures never give away a secret.** Citizen and Peddler screens share one layout, and nothing on a shared screen hints at a role.
- **Words are never painted into a picture.** The game draws them, so they stay sharp and correct.
- **The logo and the lizards come from the original drawings.** Redraw or cut them out. Do not generate a new version from words alone.
- **A person picks the layout** and has the last look.

## Change this page

If you had to guess because this page has no rule, add one line in the same pull request and say why.
