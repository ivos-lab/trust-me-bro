class_name MeetingCallScreen
extends Control

## Tells every phone who called the meeting, then how many players got fooled and where.
## It never says who was fooled. It hides itself when it is done.

signal finished

const PURPLE := Color("8066cc")
const PURPLE_FADE_SEC := 0.4
const CALL_SEC := 1.0
const RESULT_SEC := 2.5
# Long enough for one part to fold away before the next one comes in.
const FOLD_AWAY_SEC := 0.5
# The yellow panel runs off the screen, so its word has the space from here to the screen's edge.
const WORD_SPACE_LEFT := 466.0
const WORD_MARGIN := 46.0
const PLACE_CARD_SCENE := preload("res://ui/meeting_call/place_card.tscn")

@onready var _tint: ColorRect = %Tint
@onready var _stage: Control = $Stage
@onready var _call: Control = %Call
@onready var _caller_skin: TextureRect = %CallerSkin
@onready var _caller_name_label: Label = %CallerNameLabel
@onready var _shout_animation: AnimationPlayer = %ShoutAnimation
@onready var _one_place: Control = %OnePlace
@onready var _one_place_card: PlaceCard = %OnePlaceCard
@onready var _one_place_label: Label = %OnePlaceLabel
@onready var _tie: Control = %Tie
@onready var _tie_cards: Control = %TieCards
@onready var _tie_label: Label = %TieLabel
@onready var _nobody: Control = %Nobody


## Fooled places are workstation names. More than one is a tie, and none means nobody was fooled.
func show_meeting_call(caller: PlayerInfo, fooled_count: int, fooled_places: Array) -> void:
	_caller_name_label.text = caller.display_name
	_caller_skin.self_modulate = CharacterColors.get_color(caller.color_id)
	_fit_word(_call.find_child("Word"))
	_fit_word(_one_place.find_child("Word"))
	show()
	_shout_animation.play("shout")

	# White leaves the town as it is, so the purple comes in slowly.
	_tint.color = Color.WHITE
	var tween := create_tween()
	tween.tween_property(_tint, "color", PURPLE, PURPLE_FADE_SEC)
	_add_part(tween, _call, CALL_SEC)
	_add_part(tween, _prepare_result(fooled_count, fooled_places), RESULT_SEC)
	tween.tween_callback(_finish)


# Fills in the words and pictures of the result, and returns the part of the scene that shows it.
func _prepare_result(fooled_count: int, fooled_places: Array) -> Control:
	var players := "1 player" if fooled_count == 1 else "%d players" % fooled_count
	if fooled_places.is_empty():
		return _nobody
	if fooled_places.size() == 1:
		_one_place_label.text = "%s got" % players
		_one_place_card.show_place(fooled_places[0])
		return _one_place
	_tie_label.text = "%s each at %d places" % [players, fooled_places.size()]
	for old_card: Node in _tie_cards.get_children():
		old_card.free()
	for place: String in fooled_places:
		var card: PlaceCard = PLACE_CARD_SCENE.instantiate()
		_tie_cards.add_child(card)
		card.show_place(place)
	return _tie


# The part folds in with its word coming letter by letter, stays for a while, then folds away.
func _add_part(tween: Tween, part: Control, seconds: float) -> void:
	var letters: Array[Control] = []
	letters.assign(part.find_child("Word").get_children())
	tween.tween_callback(UiMotion.fold_in.bind(part, letters))
	tween.tween_interval(seconds)
	tween.tween_callback(UiMotion.fold_out.bind(part))
	tween.tween_interval(FOLD_AWAY_SEC)


# Wide phones show more of the yellow panel, so the word grows and stays in the middle of it.
func _fit_word(word: Control) -> void:
	var space := size.x - _stage.position.x - WORD_SPACE_LEFT
	var word_scale := minf((space - WORD_MARGIN * 2.0) / word.size.x, 1.0)
	word.scale = Vector2(word_scale, word_scale)
	word.position.x = WORD_SPACE_LEFT + (space - word.size.x * word_scale) / 2.0


func _finish() -> void:
	hide()
	finished.emit()
