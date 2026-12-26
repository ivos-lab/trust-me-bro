extends GdUnitTestSuite

## Tests for which workstations a brownout can shut down.


func test_requires_power_requires_power_returns_true() -> void:
	var workstation := _create_workstation(WorkstationResource.PowerBehavior.REQUIRES_POWER)

	var requires_power: bool = workstation.requires_power()

	assert_bool(requires_power).is_true()


func test_requires_power_battery_powered_returns_false() -> void:
	var workstation := _create_workstation(WorkstationResource.PowerBehavior.BATTERY_POWERED)

	var requires_power: bool = workstation.requires_power()

	assert_bool(requires_power).is_false()


func test_requires_power_unaffected_returns_false() -> void:
	var workstation := _create_workstation(WorkstationResource.PowerBehavior.UNAFFECTED)

	var requires_power: bool = workstation.requires_power()

	assert_bool(requires_power).is_false()


func _create_workstation(power_behavior: WorkstationResource.PowerBehavior) -> WorkstationResource:
	var workstation := WorkstationResource.new()
	workstation.power_behavior = power_behavior
	return workstation
