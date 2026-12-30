class_name VerdictRules

## Decides whether a verdict is correct and whether it counts, with no node or network
## dependencies.
##
## WorkstationRules decides whether a player may give a verdict at all.


## Host only, because a phone must never learn a post's factuality.
static func is_correct(factuality: PostResource.Factuality, verdict: VerdictState.Verdict) -> bool:
	match factuality:
		PostResource.Factuality.TRUE:
			return verdict == VerdictState.Verdict.SHARE
		PostResource.Factuality.FALSE:
			return verdict == VerdictState.Verdict.REPORT
		PostResource.Factuality.LACKS_EVIDENCE:
			return verdict == VerdictState.Verdict.UNDECIDED
		_:
			return false


## Returns whether a verdict moves the blue/red bar and counts at the megaphone. Only an active
## Citizen's does, so the Peddler can't give wrong verdicts on purpose to help red.
## Only for the bar and the megaphone. Never use it for Check Cards: the Peddler earns them too, and
## a Peddler without any would stand out.
static func is_counted(role: RoleRules.Role, is_voted_out: bool) -> bool:
	return role == RoleRules.Role.CITIZEN and not is_voted_out
