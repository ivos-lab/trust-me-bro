# Trust Me Bro glossary

The words this project uses for the game's ideas. Use them in code, scenes, UI text and tests, and skip the words listed under _Avoid_. This file names the game's shared concepts, active workstations, and evidence card types. Specific situations, posts, and source records live in the game's data files.

## How the words fit together

Players join a **lobby** and play a **match** about one **situation**. Each player gets a secret **role**: most are **Citizens**, and one is the **Peddler**. **Posts** land in the **feed**, and some of them are **fakes**. Citizens take posts to **workstations** and run **checks**: each check finishes a short **minigame** and shows one **record** beside the post. Players can **compare records** across workstations, **tear** a **planted fake**, and give each post a **verdict**. Earned **check cards** and **trace cards** go into the player's **notebook** as **evidence cards**. The Peddler uploads fake posts at a **Pisonet** and **interferes** with checks by placing planted fakes or triggering a **brownout**. Any player can call a **meeting** to present evidence cards and **vote**. Play pushes the **blue/red bar** toward one side, and the side ahead when the **match timer** runs out wins.

## People

**Player**:
A person in a lobby, playing on their own phone.

**Host**:
The player whose phone creates the lobby and runs the match over LAN.
_Avoid_: server (for LAN play)

**Facilitator**:
The teacher or researcher who runs a play session and its settings. A facilitator does not play.
_Avoid_: admin, game master

**Character**:
The town resident a player appears as. Other players see the character, never the role.
_Avoid_: avatar, skin

**Role**:
Citizen or Peddler. Only the player's own phone shows it.

**Citizen**:
Every player who is not the Peddler. Citizens check posts, give verdicts and try to find the Peddler.
_Avoid_: crewmate, checker, fact-checker

**Peddler**:
The one hidden player in a match who plants fakes and interferes with checks.
_Avoid_: impostor, faker, troll

## The match

**Lobby**:
The players who joined with the same short code. One lobby plays one match at a time.
_Avoid_: room, server

**Match**:
One game in a lobby, from the role reveal to the end screen.
_Avoid_: round, level

**Situation**:
The fictional real-life question a match is about, such as whether classes are suspended. A situation sets the map, the posts and the sources.
_Avoid_: scenario, level, pack

**Topic**:
What a group of situations is about, such as a virus outbreak, a class suspension or El Niño. The host picks the topic, and the game picks one of its situations at random. The topic never tells players whether the claim holds.
_Avoid_: theme, category

**Match timer**:
The one countdown for a whole match. It pauses during meetings.
_Avoid_: round timer

**Blue/red bar**:
The one tug-of-war meter of a match. Blue is the Citizens' side and red is the Peddler's side. The side ahead when the match timer runs out wins.
_Avoid_: score bar, trust meter

**Claim**:
The one statement a situation is about, such as "There is a Ravel virus outbreak in Lunaria City." Checking posts is how players find out whether it holds.
_Avoid_: headline

**Segment**:
One of the six parts a situation is split into: who, what, when, where, why and how. 
_Avoid_: category, aspect

**Reconnecting**:
A player whose phone lost connection during a match. Their seat is held for the grace period, about 5 seconds and still to be tuned, and they can rejoin until it runs out.
_Avoid_: dropped, disconnected, lagged

**Out**:
A player whose grace period ran out, or who left on purpose. Out is final for that match: the seat never comes back.
_Avoid_: kicked, eliminated

**Host handover**:
When the host's phone loses connection, the first connected player in join order who has not hosted yet becomes the new host and the match goes on under the same lobby code. The old host is Reconnecting like any other player, goes to the back of the line, and only hosts again if no one else can. A host that loses every client at once steps down the same way, because its own network is the likely cause. Players see no reconnecting notice while seats move to the new host; only a failed handover shows a lost connection.
_Avoid_: host migration, failover

## Posts
**Factuality**:
Whether a post is true, false or lacks evidence, as written in the situation's data. Players never see it directly; checks and records are how they find it out. Only the host reads it.
_Avoid_: truth, label, verdict, answer

**Feed**:
The list of posts that every player sees, each with the time it landed.
_Avoid_: timeline, inbox

**Post**:
One item in the feed that makes a claim. A post is true, false, or lacks evidence.
_Avoid_: news, article

**Source**:
The person, page or office behind a post. Checking who is behind a post means checking its source.

**Fake**:
A false post. A Peddler fake is planted on purpose. A situation fake comes from a townsperson who believes it.
_Avoid_: hoax

**Save**:
To keep a post to carry to workstations. A player saves up to 3 posts, and a save clears when that player gives a verdict on the post or drops it. Saving locks nothing for other players.
_Avoid_: bookmark, pin

## Checking

**Workstation**:
A place on the map where a player checks a **post**. The 8 active workstations are **Barangay Hall**, **Print Shop**, **Pisonet** (East and West share one **record** pool and count as one workstation type for the cross-check bonus), **Sari-Sari Store**, **Radio Booth**, **Health Center**, **Supermarket**, and **Barangay Gym**. All 8 support one-record **checks**, Peddler planting, and **tears**. Supermarket and Barangay Gym return **Nothing here** on current situations until future situations add records for them.
_Avoid_: station, terminal

**Post list**:
The list a player picks a post from when they open a workstation. Saved posts come first, then every other post in the feed.
_Avoid_: picker, menu

**Check**:
Running a **workstation** on one carried **post**: finish a short touch **minigame**, then inspect one **record** beside the post. Each post has 2 to 4 eligible workstations; ineligible workstations return **Nothing here**.
_Avoid_: task, puzzle

**Minigame**:
A short, Among Us-style touch activity (1 to 2 gestures, 2 to 6 seconds) finished at a **workstation** before its **record** appears. It never decides a post's **factuality** or a **verdict**.
_Avoid_: puzzle, quiz

**Record**:
The single genuine or Peddler-planted piece of evidence shown beside the carried **post** after finishing a **workstation**'s **minigame**. There is no shared Seal, Age, or Copies detail, no 3 to 5 card selection, no filler cards, and no automatic green, red, or yellow result. Each workstation has its own presentation and one consistent fake clue:
- **Barangay Hall**: issuing office missing from the town directory
- **Print Shop**: mismatched typeface on a disputed line
- **Pisonet**: changed domain ending in `website_url`
- **Sari-Sari Store**: claims firsthand (`Eyewitness`), then contradicts as secondhand
- **Radio Booth**: claimed `aired_at` falls outside the fixed broadcast schedule
- **Health Center**: mismatched `advisory_date` year in the fixed header
- **Supermarket**: Store Stock Sign contradicts the stocked or empty shelf sprite behind it
- **Barangay Gym**: Event Banner contradicts the crowded or empty covered-court sprite behind it
_Avoid_: result, result card, filler card, sticker, stamp

**Compare records**:
A temporary side-by-side view showing the carried **post** with **records** inspected across **workstations** during the current investigation. It clears once a **verdict** is submitted.
_Avoid_: result card, notebook entry

**Verdict**:
A player's final judgment on a carried **post**: **Share**, **Report**, or **Undecided**. Submitting a verdict closes that post for that player only and never stops other players from checking it. **Close** leaves the **workstation** without submitting a verdict.
_Avoid_: stamp, answer

**Tear**:
Removing a displayed **record** for a **post** with no **verdict** yet before submitting one. Each player has 2 tears per **match**, gets an immediate private outcome, and removes the record for everyone viewing it with no scrap, stub, or visitor strip. Tearing a **planted fake** unlocks genuine records again, refunds the tear, and awards a place-only **trace card** (unless the **Peddler** tore their own fake); tearing a genuine record spends 1 tear and restores it after the next **meeting** ends. The cleared slot offers **Check again** alongside **Close** and verdicts. Players cannot tear records from the **notebook**.
_Avoid_: tear down, rip, delete, sealed tear card

**Notebook**:
A player's own collection of earned **evidence cards** (**check cards** and **trace cards**). Inspected **records** do not persist in the notebook, and players cannot **tear** records from it.
_Avoid_: hand, inventory, result card

## The Peddler's moves

**Pisonet**:
A coin-operated computer shop on the map, with East and West locations that share one **record** pool and count as one **workstation** type for the cross-check bonus. It is the only place where the **Peddler** uploads a **fake** post, and it runs on battery during a **brownout** so **checks**, **tears**, and fake uploads continue. Pisonet keeps no sign-in logs.
_Avoid_: internet cafe, computer shop, sign-in log, log card

**Interfere**:
A **Peddler** move that disrupts checking: placing a **planted fake** at a **workstation** or triggering a **brownout**.
_Avoid_: sabotage, hack

**Planted fake**:
A fake **record** the **Peddler** plants at a **workstation** for a **post**. At most one workstation can be compromised per post at a time, and planting is blocked everywhere during a **brownout**. Players spot a planted fake through that workstation's one consistent fake clue, not universal Seal or Age flaws.
_Avoid_: look-alike, spoof, decoy

**Brownout**:
A town-wide power cut triggered when the **Peddler** flips a power box. Print Shop, Radio Booth, Health Center, and Supermarket close; Barangay Hall, Sari-Sari Store, and Barangay Gym stay open; and **Pisonet** runs on battery so **checks**, **tears**, and fake uploads continue. Planting fake **records** is blocked everywhere during a brownout.
_Avoid_: blackout, power outage

## Meetings

**Evidence card**:
A card in a player's **notebook** that the player can present at a **meeting**: either a **check card** or a **trace card**. There are no log cards or sealed tear cards.
_Avoid_: clue, item, result card, log card, sealed tear card

**Check card**:
An **evidence card** earned on a correct **Share** or **Report** **verdict**. It shows the checked **workstation**(s), the **post**, and the submitted verdict.
_Avoid_: result card

**Trace card**:
A purple **evidence card** earned when **tearing** a **planted fake** (unless the **Peddler** tore their own fake). It shows only the **workstation** where the fake was torn, never a player name.
_Avoid_: sealed tear card, log card, stub, visitor strip

**Meeting**:
A pause in the match, called by ringing the bell, where players present evidence cards, talk and vote.
_Avoid_: emergency meeting

**Vote**:
Each player's pick of a suspect, or a skip, at the end of a meeting. A tie or a majority of skips removes no one.
_Avoid_: eject

**Spectator**:
A **Citizen** who was voted out. They can still check **workstations**, but they cannot contribute to the score anymore.
_Avoid_: ghost, dead player
