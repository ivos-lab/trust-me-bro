class_name WorkstationResource
extends Resource

## A workstation's core data

enum PowerBehavior { UNAFFECTED, REQUIRES_POWER, BATTERY_POWERED }

@export var workstation_id: StringName
@export var display_name: String
@export var power_behavior: PowerBehavior = PowerBehavior.UNAFFECTED


func requires_power() -> bool:
	return power_behavior == PowerBehavior.REQUIRES_POWER
