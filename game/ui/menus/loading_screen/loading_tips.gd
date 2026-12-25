class_name LoadingTips
extends Label

## Shows one game tip at a time and moves to the next every few seconds.
##
## Players see these before their role, so every tip must be fine for a Citizen and the Peddler.

const TIP_SEC := 2.5
const FADE_SEC := 0.2
const TIPS: Array[String] = [
	"Check a post before you give a verdict. A guess proves nothing.",
	"Who is behind the post? Check its source.",
	"What is the evidence? Look for it at a workstation.",
	"What do other sources say? Don't stop at one post.",
	"Not enough evidence? Undecided is a real answer.",
	"A shocking post can still be true. Check it first.",
	"You can save up to 3 posts to carry to workstations.",
	"Meetings pause the match timer. Show your evidence cards!",
	"If a vote ends in a tie, no one is removed.",
	"Fakes are uploaded at a pisonet. Notice who goes there.",
]

var _order: Array[String] = []
var _index := 0


func _ready() -> void:
	# A new order each time, because a short load may show only the first tip.
	_order = TIPS.duplicate()
	_order.shuffle()
	text = _order[_index]

	var tween := create_tween().set_loops()
	tween.tween_interval(TIP_SEC - FADE_SEC * 2.0)
	tween.tween_property(self, ^"modulate:a", 0.0, FADE_SEC)
	tween.tween_callback(show_next_tip)
	tween.tween_property(self, ^"modulate:a", 1.0, FADE_SEC)


## Every tip shows once before any repeats.
func show_next_tip() -> void:
	_index = (_index + 1) % _order.size()
	text = _order[_index]
