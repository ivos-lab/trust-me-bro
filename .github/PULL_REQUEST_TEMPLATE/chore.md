<!--
CHORE (enabler: setup, tooling, deps, CI, docs) → development
PR title: same format as a commit, e.g. chore(game): set up android export preset, chore(deps): bump addon, docs: add team conventions
-->

## Linked issues
<!--
One issue per line. Use "Closes", not "Refs", or Linear won't move the issue.
Several issues in one PR? One Closes line each. 
To mention an issue without changing its status: Related to IV-xx
-->
Closes IV-

## What changed
<!-- The setup, tooling, dependency, CI or docs change, and why it's needed. -->


## Do teammates need to do anything after pulling?
<!-- Tick one. If yes, write the exact steps so nobody has to ask. -->
- [ ] No, nothing to do
- [ ] Yes:
  1. 
  2. 

<!-- Examples: install or update the .NET SDK / SpacetimeDB CLI, switch Godot version, run git lfs install, re-import the project, regenerate bindings. -->

## How I checked it works
- [ ] Project opens in Godot with no new errors or warnings
- [ ] Server module still builds
- [ ] Game still runs
- [ ] Other: 

## Parts changed
- [ ] `game` – Godot client (project settings, export presets)
- [ ] `server` – SpacetimeDB module
- [ ] `bindings`
- [ ] `deps` – addon or package versions
- [ ] `repo` – root files (.gitignore, .gitattributes, README, LFS)
- [ ] `ci`
- [ ] `docs`

## Checklist
- [ ] Branched from the latest `development`
- [ ] Ran the game after the last merge and before pushing
- [ ] Names follow the conventions
- [ ] Diff is under the size limit ≤ 450
- [ ] Reviewer requested 

