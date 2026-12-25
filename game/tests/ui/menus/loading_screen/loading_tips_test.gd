extends GdUnitTestSuite

## Tests that the loading screen shows the tips and that every tip gets its turn.

const SCENE := "res://ui/menus/loading_screen/loading_screen.tscn"
const TIP_COUNT := 10
# A little longer than one tip stays on screen.
const NEXT_TIP_WAIT_MSEC := 2800

var _tips: LoadingTips


func before_test() -> void:
	var screen: LoadingScreen = auto_free((load(SCENE) as PackedScene).instantiate())
	add_child(screen)
	_tips = screen.get_node("%TipLabel")


func test_there_are_ten_different_tips() -> void:
	var unique_tips: Dictionary[String, bool] = {}
	for tip: String in LoadingTips.TIPS:
		unique_tips[tip] = true

	assert_int(unique_tips.size()).is_equal(TIP_COUNT)


func test_show_next_tip_shows_every_tip_before_repeating() -> void:
	var first_tip := _tips.text
	var shown_tips: Array[String] = []
	for turn: int in TIP_COUNT:
		shown_tips.append(_tips.text)
		_tips.show_next_tip()

	assert_array(shown_tips).contains_exactly_in_any_order(LoadingTips.TIPS)
	assert_str(_tips.text).is_equal(first_tip)


func test_tip_changes_by_itself() -> void:
	var first_tip := _tips.text

	await await_millis(NEXT_TIP_WAIT_MSEC)

	assert_str(_tips.text).is_not_equal(first_tip)
