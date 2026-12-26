extends Control

## Every shared move on plain parts. Press a button to see its part move.

const FIRST_SCREEN_COLOR := Color("547d90")
const SECOND_SCREEN_COLOR := Color("786e55")

@onready var _background: ColorRect = %Background
@onready var _panel: Control = %Panel
@onready var _panel_pieces: Array[Control] = [%PanelTitle, %PanelButton1, %PanelButton2]
@onready var _card: Control = %Card
@onready var _turning_card: Control = %TurningCard
@onready var _card_back: Control = %CardBack
@onready var _card_front: Control = %CardFront
@onready var _word: Control = %Word
@onready var _letters: Array[Control] = [%Letter1, %Letter2, %Letter3, %Letter4, %Letter5]
@onready var _screen_number: Label = %ScreenNumber
@onready var _cover: Control = %Cover


func _ready() -> void:
	for button: Button in find_children("*", "Button"):
		button.button_down.connect(UiMotion.press_button.bind(button))
	%PlayPanel.pressed.connect(_toggle_part.bind(_panel, _panel_pieces))
	%PlayCard.pressed.connect(_toggle_part.bind(_card, [] as Array[Control]))
	%PlayTurn.pressed.connect(UiMotion.turn_card_over.bind(_turning_card, _show_other_side))
	%PlayWord.pressed.connect(_toggle_part.bind(_word, _letters))
	%PlayScreen.pressed.connect(UiMotion.change_screen.bind(_cover, _show_next_screen))


func _toggle_part(whole: Control, pieces: Array[Control]) -> void:
	if whole.visible:
		UiMotion.fold_out(whole)
	else:
		UiMotion.fold_in(whole, pieces)


func _show_other_side() -> void:
	_card_front.visible = not _card_front.visible
	_card_back.visible = not _card_front.visible


func _show_next_screen() -> void:
	var is_first := _screen_number.text == "1"
	_screen_number.text = "2" if is_first else "1"
	_background.color = SECOND_SCREEN_COLOR if is_first else FIRST_SCREEN_COLOR
