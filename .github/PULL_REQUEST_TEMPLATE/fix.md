<!--
BUG FIX → development
PR title: same format as a commit, e.g. fix(server): stop duplicate players on rejoin
-->

## Linked issues
<!--
One issue per line. Use "Closes", not "Refs", or Linear won't move the issue.
Several issues in one PR? One Closes line each. 
To mention an issue without changing its status: Related to IV-xx
-->
Closes IV-

## The bug
<!-- What went wrong, in one or two sentences. -->


## Steps to reproduce (before this fix)
1. 
2. 

## Media with Short Description
Expected: 
Actual: 

## Cause
<!-- Why it happened. "Not sure" is allowed, but say what you found. -->


## The fix
<!-- What you changed and why it fixes the cause, not just the symptom. -->


## How I checked it's fixed
- [ ] Followed the steps above and the bug no longer happens
- [ ] Godot editor (desktop)
- [ ] Android phone – model: 


## What else could break
<!-- Other features that touch the same code. Reviewers should retest these. -->
- 

## Parts changed
- [ ] `game` – Godot client
- [ ] `server` – SpacetimeDB module
- [ ] `assets`
- [ ] `bindings`
- [ ] `repo`



## Checklist
- [ ] Branched from the latest `development`
- [ ] Ran the game after the last merge and before pushing
- [ ] Names follow the conventions
- [ ] Diff is under the size limit ≤ 450
- [ ] Reviewer requested 
