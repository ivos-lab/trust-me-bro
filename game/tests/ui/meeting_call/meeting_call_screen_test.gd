extends GdUnitTestSuite

## Tests what the meeting call tells players for one place, a tie and nobody fooled.

const SCENE := preload("res://ui/meeting_call/meeting_call_screen.tscn")
# Longer than the call and the result together.
const WHOLE_CALL_MSEC := 6000

var _screen: MeetingCallScreen
var _caller: PlayerInfo


func before_test() -> void:
	_screen = auto_free(SCENE.instantiate())
	add_child(_screen)
	_caller = PlayerInfo.new()
	_caller.display_name = "Mia"
	_caller.color_id = CharacterColors.COLOR_GREEN


func test_call_shows_the_caller() -> void:
	_screen.show_meeting_call(_caller, 0, [])

	assert_str(_get_text("%CallerNameLabel")).is_equal("Mia")


func test_nobody_fooled_shows_nobody() -> void:
	assert_object(_screen._prepare_result(0, [])).is_same(_screen.get_node("%Nobody"))


func test_one_place_shows_its_count_and_name() -> void:
	var result := _screen._prepare_result(1, ["Radio Booth"])

	assert_object(result).is_same(_screen.get_node("%OnePlace"))
	assert_str(_get_text("%OnePlaceLabel")).is_equal("1 player got")
	assert_str(_get_text("%OnePlaceCard/%NameLabel")).is_equal("Radio Booth")


func test_tie_shows_a_picture_of_every_place() -> void:
	var places: Array = WorkstationIds.ALL.map(
		func(workstation_id: String) -> String: return workstation_id.capitalize()
	)

	var result := _screen._prepare_result(2, places)

	assert_object(result).is_same(_screen.get_node("%Tie"))
	assert_str(_get_text("%TieLabel")).is_equal("2 players each at 8 places")
	assert_int(_screen.get_node("%TieCards").get_child_count()).is_equal(places.size())
	for card: PlaceCard in _screen.get_node("%TieCards").get_children():
		var picture: Polygon2D = card.get_node("%Picture")
		assert_object(picture.texture).is_not_null()


func test_call_hides_itself_when_done() -> void:
	_screen.show_meeting_call(_caller, 1, ["Pisonet"])

	await assert_signal(_screen).wait_until(WHOLE_CALL_MSEC).is_emitted("finished")
	assert_bool(_screen.visible).is_false()


func _get_text(node_path: String) -> String:
	var label: Label = _screen.get_node(node_path)
	return label.text
