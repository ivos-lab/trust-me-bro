---
status: proposed
---

# Results are private, and no post closes for everyone

Decided on 8 December 2026 while building IV-95 [S-32] Workstation framework; the team confirms it in that pull request. A check's result goes only to the player who ran it, and nothing a player does closes a post for the other players. Any player can check any post at any time, before or after others, so no one is kept from finding evidence because another player found it first.

This replaces the earlier rule that a Share or Report verdict closed the post for everyone in the match.

## Considered options

- **A Share or Report verdict closes the post for everyone (the earlier rule).** Rejected. The first player to give a verdict stops everyone else from checking that post.

## Consequences

- The workstation framework has no closed state: no `is_closed` on a post, no `close_post()`, no `post_closed` signal, no "post already has a verdict" refusal, and no `post_closed` flag on a result.
- A player can check a post again after their own verdict but earns no new points for it. IV-87 [S-24] Give a verdict owns that rule.
- A save clears when that player gives a verdict on the post, or drops it (IV-85 [S-22] Save posts to check).
- What counts as an "open" post for scoring is not decided yet. IV-80 [S-17] Unchecked posts cost points, IV-87, IV-88 [S-25] Wait when the evidence isn't there yet and IV-177 [S-64] Overtime rules are marked pending that decision, which comes after the workstation design.
