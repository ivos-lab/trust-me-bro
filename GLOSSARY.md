# Trust Me Bro glossary

The words this project uses for the game's ideas. Use them in code, scenes, UI text and tests, and skip the words listed under _Avoid_. This file names the game's shared concepts, active workstations, and evidence card types. Specific situations, posts, and source records live in the game's data files.

## How the words fit together

Players join a **lobby** and play a **match** about one **situation**. Each player gets a secret **role**: most are **Citizens**, and one is the **Peddler**. **Posts** land in the **feed**, and some of them are **fake posts**. Citizens **carry** a post to **workstations** and run **checks**: each check finishes a short **minigame** and shows one **record** beside the post. Players can **compare records** across workstations, **tear** (or tear down) a **fake record**, and give each post a **verdict**. Earned **check cards** and **trace cards** go into the player's **notebook** as **evidence cards**. The Peddler can **upload a fake post** at a **Pisonet**, **plant a fake record** at a workstation, or trigger a **brownout**. Any active player can call a **meeting** to present evidence cards and **vote**. Play pushes the **blue/red bar** toward one side, and the side ahead when the **match timer** runs out wins.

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
The one hidden player in a match who can **upload a fake post**, **plant a fake record**, and trigger a **brownout**.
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

**Fake post**:
A false **post** in the **feed**. The **Peddler** uploads some fake posts at a **Pisonet**, and townspeople who believe them post the rest.
_Avoid_: fake, hoax

**Carry**:
To pick one **post** to carry across **workstations** while investigating it. A player carries one post at a time, and the slot clears when that player submits a **verdict** or drops the post. Carrying a post never blocks other players from checking it.
_Avoid_: save, bookmark, pin

## Checking

**Workstation**:
A place on the map where a player checks a **post**. The 8 active workstations are **Barangay Hall**, **Print Shop**, **Pisonet** (East and West share one **record** pool and count as one workstation type for the cross-check bonus), **Sari-Sari Store**, **Radio Booth**, **Health Center**, **Supermarket**, and **Barangay Gym**. All 8 support one-record **checks**, **planting a fake record**, and **tears**. Ineligible workstations for a post return **Nothing here**.
_Avoid_: station, terminal

**Post list**:
The list a player picks a **post** from when choosing which post to carry to **workstations**, showing unanswered posts for that player. It opens when a player picks a post from the **feed**, or, optionally, when a player taps Use at a **workstation** without a carried post, before the **minigame** starts.
_Avoid_: picker, menu

**Check**:
Running a **workstation** on one carried **post**: finish a short touch **minigame**, then inspect one **record** beside the post. Each post has 2 to 4 eligible workstations; ineligible workstations return **Nothing here**.
_Avoid_: task, puzzle

**Minigame**:
A short touch activity completed at a **workstation** before its **record** appears. It never decides a post's **factuality** or a **verdict**.
_Avoid_: puzzle, quiz

**Record**:
The single genuine or **fake record** shown beside the carried **post** after finishing a **workstation**'s **minigame**. The game never marks whether a record is genuine or agrees with the post. Each workstation has its own presentation and one consistent flaw:
- **Barangay Hall**: issuing office missing from the town directory
- **Print Shop**: mismatched typeface on a disputed line
- **Pisonet**: changed domain ending in the web address
- **Sari-Sari Store**: claims firsthand eyewitness knowledge, then contradicts it as secondhand
- **Radio Booth**: claimed air time falls outside the fixed broadcast schedule
- **Health Center**: mismatched year in the advisory's fixed header
- **Supermarket**: Store Stock Sign contradicts whether the shelves behind it are stocked or empty
- **Barangay Gym**: Event Banner contradicts whether the covered court behind it is crowded or empty
_Avoid_: result, result card, filler card, sticker, stamp

**Compare records**:
A temporary side-by-side view showing the carried **post** with **records** inspected across **workstations** during the current investigation. It clears once a **verdict** is submitted.
_Avoid_: result card, notebook entry

**Verdict**:
A player's final judgment on a carried **post**: **Share**, **Report**, or **Undecided**. Submitting a verdict gives immediate private feedback, closes that post for that player only, and never stops other players from checking it. A correct **Share** (true post) or **Report** (false post) earns a **check card** and pushes the **blue/red bar** toward blue, with a cross-check bonus for inspecting two different workstation types before answering. A correct **Undecided** (when available evidence cannot establish truth) gives a small move toward blue with no card. Wrong verdicts push the bar toward red and earn no card. **Close** leaves the **workstation** without submitting a verdict.
_Avoid_: stamp, answer

**Tear** (or **tear down**):
Removing a displayed **record** for a **post** with no **verdict** yet before submitting one. Each player has 2 tears per **match**, receives an immediate private outcome, and removes the record for everyone viewing it. Tearing a **fake record** unlocks genuine records again for that post (other compromised posts at that workstation stay fake until torn), refunds the tear, and awards a place-only **trace card**, and the **Peddler** can replant a fake record for the same post after a tear. When the **Peddler** tears their own fake record, they still get the place-only trace card (a self-report bluff), but the tear is spent with no refund and they cannot replant a fake record for that post. Tearing a genuine record spends 1 tear and restores it after the next **meeting** ends. When tearing at the workstation the player is currently standing at, the cleared slot offers **Check again** alongside **Close** and verdict controls. Players cannot tear records from the **notebook**.
_Avoid_: rip, delete, sealed tear card, stub, visitor strip

**Notebook**:
A player's own collection of earned **evidence cards** (**check cards** and **trace cards**). Inspected **records** do not persist in the notebook, and players cannot **tear** records from it.
_Avoid_: hand, inventory, result card

## The Peddler's moves

**Pisonet**:
A coin-operated computer shop on the map, with East and West locations that share one **record** pool and count as one **workstation** type for the cross-check bonus. It is the only place where the **Peddler** can **upload a fake post**, and it runs on battery during a **brownout** so **checks**, **tears**, and fake post uploads continue.
_Avoid_: internet cafe, computer shop, sign-in log, log card

**Upload a fake post**:
The **Peddler**'s move at a **Pisonet** that adds a **fake post** to the **feed**. It continues on battery during a **brownout**.
_Avoid_: plant a fake

**Fake record**:
A false **record** the **Peddler** plants at a **workstation**, replacing genuine records for eligible posts checked at that workstation until each post's fake record is **torn**. At most one workstation is compromised at a time, so checking another workstation still shows genuine records. Players spot a fake record through that workstation's one consistent flaw.
_Avoid_: look-alike, planted fake, spoof, decoy, fake source, fake reference

**Plant a fake record**:
The **Peddler**'s move at an eligible **workstation** to compromise it with **fake records** across its eligible posts. At most one workstation is compromised at a time, and planting is blocked everywhere during a **brownout**. After another player **tears** a post's fake record, the Peddler can replant for that post; after a self-tear, they cannot.
_Avoid_: interfere, sabotage, hack

**Brownout**:
A town-wide power cut triggered when the **Peddler** flips a power box down. Print Shop, Radio Booth, Health Center, and Supermarket close; Barangay Hall, Sari-Sari Store, and Barangay Gym stay open; and **Pisonet** runs on battery so **checks**, **tears**, and **fake post** uploads continue. **Planting a fake record** is blocked everywhere during a brownout. Active players can still call a **meeting** during a brownout, and power stays out afterward until someone flips the power box back up (which awards no card).
_Avoid_: blackout, power outage

## Meetings

**Evidence card**:
A card generated by the game and kept in a player's **notebook** across **meetings**: either a **check card** or a **trace card**. Cards never name a player, and each card can be shown at most once per meeting.
_Avoid_: clue, item, result card, log card, sealed tear card

**Check card**:
An **evidence card** earned on a correct **Share** or **Report** **verdict**. It shows the checked **workstation**(s), the **post**, and the submitted verdict.
_Avoid_: result card

**Trace card**:
A purple **evidence card** earned when **tearing** a **fake record**, including when the **Peddler** tears their own fake record (a self-report bluff). It shows only the **workstation** where the fake record was torn, never a player name.
_Avoid_: sealed tear card, log card, stub, visitor strip

**Meeting**:
A pause in the **match**, called by any active player using the megaphone, where the game anonymously announces where the most players submitted wrong **verdicts** since the last megaphone call (naming all tied workstations, or saying nobody got fooled). Active players then take presenter turns (caller first) to chat and show up to one **evidence card** while other players' chat is locked, followed by open text chat for active players (with up to one more card each, once per card per meeting), and a **vote**.
_Avoid_: emergency meeting

**Vote**:
Each active player's pick of a suspect, or a skip, at the end of a **meeting**. Votes stay hidden until all active players vote or time runs out, then reveal together with names. Voting out the **Peddler** wins the match for **Citizens**; voting out a Citizen makes them a **Spectator** with no direct **blue/red bar** penalty; a tie or Skip getting the most votes removes no one.
_Avoid_: eject

**Spectator**:
A **Citizen** who was voted out. They can still check **workstations** and look at **records**, but they cannot affect the match: no **blue/red bar** movement, no **tearing** records, no **evidence cards**, not counted in the megaphone summary, no using the megaphone, no chat, and no **voting**.
_Avoid_: ghost, dead player
