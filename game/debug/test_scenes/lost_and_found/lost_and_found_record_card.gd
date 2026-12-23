class_name LostAndFoundRecordCard
extends Control

## A logbook entry on paper. It shows only what a phone may receive.

@onready var _title_label: Label = %TitleLabel
@onready var _item_label: Label = %ItemLabel
@onready var _found_at_label: Label = %FoundAtLabel
@onready var _logged_at_label: Label = %LoggedAtLabel
@onready var _body_label: Label = %BodyLabel


func show_record(record: Dictionary) -> void:
	_title_label.text = record["title"]
	_item_label.text = record["item_name"]
	_found_at_label.text = record["found_at"]
	_logged_at_label.text = record["logged_at"]
	_body_label.text = record["body"]
