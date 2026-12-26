extends GdUnitTestSuite

## Tests that the bar moves with verdicts and with updates from the host.

const REPORT := VerdictState.Verdict.REPORT

var _sync: BlueRedBarSync
var _shown: Array[int] = []


func before_test() -> void:
	_shown = []
	_sync = auto_free(BlueRedBarSync.new())
	add_child(_sync)
	_sync.bar_changed.connect(func(blue_share: int) -> void: _shown.append(blue_share))


func test_score_verdict_moves_the_bar_both_ways() -> void:
	_sync.score_verdict(REPORT, true, 1)
	_sync.score_verdict(REPORT, false, 1)

	assert_int(_shown.size()).is_equal(2)
	assert_int(_shown[0]).is_greater(BlueRedBarRules.START_BLUE_SHARE)
	assert_int(_shown[1]).is_less(_shown[0])


func test_new_host_goes_on_from_the_bar_it_was_sent() -> void:
	_sync.sync_bar(80)

	_sync.score_verdict(REPORT, true, 1)

	assert_int(_sync.blue_share).is_greater(80)
