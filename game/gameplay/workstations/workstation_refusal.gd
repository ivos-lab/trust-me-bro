@abstract class_name WorkstationRefusal

## Explains why the host refused something a player tried at a workstation.
##
## Each action has its own subclass with its own reasons, so a rule can only return reasons that
## fit its action. This base holds only what every action shares. The host sends the reason, and the
## phone looks up the line the player sees.

const UNPOWERED_MESSAGE := "This workstation is not powered."

## The line the player sees.
var message: String
