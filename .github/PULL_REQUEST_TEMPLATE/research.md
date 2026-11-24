<!--
FEATURE (user story) → development
PR title: same format as a commit, e.g. feat(game): add room code screen
-->

## Linked issues
<!--
One issue per line. Use "Closes", not "Refs", or Linear won't move the issue.
Several issues in one PR? One Closes line each. 
To mention an issue without changing its status: Related to IV-xx
-->
Closes IV-

## What the player can do now
<!-- 1–3 sentences from the player's point of view. -->


## Acceptance criteria
<!-- Copy them from the user story in Linear and tick each one this PR meets. -->
- [ ] 
- [ ] 

## Screenshots / clip
<!-- Show it working. A short screen recording works best for gameplay. -->


## How to test
<!-- Steps a reviewer can follow, starting from a fresh pull of this branch. -->
1. 
2. 

## Parts changed
- [ ] `game` – Godot client (GDScript, scenes, project settings, export presets)
- [ ] `server` – SpacetimeDB module (C#)
- [ ] `assets` – art, audio, fonts
- [ ] `bindings` – generated SpacetimeDB client code
- [ ] `repo` – root files (.gitignore, .gitattributes, README, LFS)

Scenes edited (each claimed on its Linear issue before editing):
- 

## Tested on
- [ ] Godot editor (desktop)
- [ ] Android phone – model: 
- [ ] LAN session with 2+ players

## Checklist
- [ ] Branched from the latest `development`
- [ ] Ran the game after the last merge and before pushing
- [ ] Names follow the conventions
- [ ] Diff is under the size limit ≤ 450
- [ ] Reviewer requested 
