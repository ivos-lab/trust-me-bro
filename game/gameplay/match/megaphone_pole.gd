class_name MegaphonePole
extends Node2D

signal used_megaphone
signal showed_screen
signal hidden_screen

@onready var megaphone: TextureButton = %PoleButton
@onready var close_button: Button = %CloseButton
@onready var use_megaphone: Button = %UseMegaphoneButton
@onready var screen: Control = %Screen


func _ready() -> void:
	megaphone.pressed.connect(_show_screen)
	close_button.pressed.connect(_hide_screen)
	use_megaphone.pressed.connect(used_megaphone.emit)
	use_megaphone.pressed.connect(_hide_screen)


func _show_screen() -> void:
	screen.visible = true
	showed_screen.emit()


func _hide_screen() -> void:
	screen.visible = false
	hidden_screen.emit()


# The button is off and counts down until the megaphone is ready.
func show_wait(seconds: int) -> void:
	use_megaphone.disabled = seconds > 0
	if seconds > 0:
		use_megaphone.text = "Wait %d" % seconds
	else:
		use_megaphone.text = "Use Megaphone"


func is_screen_open() -> bool:
	if screen.visible:
		return true
	return false
