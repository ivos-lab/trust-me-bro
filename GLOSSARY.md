# Trust Me Bro glossary

The words this project uses for the game's ideas. Use them in code, scenes, UI text and tests, and skip the words listed under _Avoid_. This file names the general ideas only. Specific situations, workstations and card types live in the game's data files.

## How the words fit together

Players join a **lobby** and play a **match** about one **situation**. Each player gets a secret **role**: most are **Citizens**, and one is the **Peddler**. **Posts** land in the **feed**, and some of them are **fakes**. Citizens take posts to **workstations** and run **checks**. Each check gives a **result**, and results become **evidence cards** in the player's **notebook**. Citizens then give each post a **verdict**. The Peddler uploads fakes at a **pisonet** and **interferes** with checks. Any player can call a **meeting** to present evidence cards and **vote**. Play pushes the **blue/red bar** toward one side, and the side ahead when the **match timer** runs out wins.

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
Whether a post is true, false or lacks evidence, as written in the situation's data. Players never see it directly; checks and results are how they find it out. Only the host reads it.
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
A place on the map where a player checks a post.
_Avoid_: station, terminal

**Post list**:
The list a player picks a post from when they open a workstation. Saved posts come first, then every other post in the feed.
_Avoid_: picker, menu

**Check**:
A short, one-gesture activity a player runs on one post at a workstation. Each workstation's check answers one question: who is behind the post, what the evidence is, or what other sources say.
_Avoid_: task, puzzle

**Result**:
What a check shows about a post. Green backs the post, red shows it is wrong, and yellow if it lacks evidence. Only the player who ran the check sees the result.
_Avoid_: sticker, stamp, answer

**Verdict**:
A player's own call on a post: Share, Report or Undecided. A verdict never stops other players from checking the post. A player can check the post again afterwards but earns no new points for it.
_Avoid_: stamp, answer

**Notebook**:
A player's own collection of results and evidence cards.
_Avoid_: hand, inventory

## The Peddler's moves

**Pisonet**:
A coin-operated computer shop on the map, and the only place where the Peddler uploads a fake.
_Avoid_: internet cafe, computer shop

**Interfere**:
The Peddler's move at a workstation that makes its check harder to read.
_Avoid_: sabotage, hack

## Meetings

**Evidence card**:
A piece of evidence in a player's notebook that the player can present at a meeting.
_Avoid_: clue, item

**Meeting**:
A pause in the match, called by ringing the bell, where players present evidence cards, talk and vote.
_Avoid_: emergency meeting

**Vote**:
Each player's pick of a suspect, or a skip, at the end of a meeting. A tie or a majority of skips removes no one.
_Avoid_: eject

**Spectator**:
A Citizen who was voted out. They watch the rest of the match.
_Avoid_: ghost, dead player
