class_name PlaceCard
extends Control

## A picture of one workstation, with its name on a tag.

const PICTURE_PATH := "res://assets/textures/ui/meeting_call/place_%s.png"

@onready var _picture: Polygon2D = %Picture
@onready var _name_label: Label = %NameLabel


## MatchSync sends a name such as "Radio Booth", and its picture is place_radio_booth.png.
func show_place(place_name: String) -> void:
	_name_label.text = place_name
	_picture.texture = load(PICTURE_PATH % place_name.to_snake_case())
