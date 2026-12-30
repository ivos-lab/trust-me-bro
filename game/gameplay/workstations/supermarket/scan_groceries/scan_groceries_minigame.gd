class_name ScanGroceriesMinigame
extends Control

## The Supermarket's scanning activity: hold every grocery on the scanner until it is scanned.
##
## Each round picks its groceries at random. Letting go too early only sends that item home.
## Finishing says nothing about the post.

signal completed
signal closed

# Long enough that an impatient player lets go too early, short enough for five items.
const SCAN_SEC := 1.0
const PROMPT_START := "Drag each item to the scanner"
const PROMPT_SCANNING := "Hold it there..."
const PROMPT_TOO_SOON := "Too soon! Hold it until it's scanned"
const PROMPT_SCANNED := "Scanned! Next item"
const PROMPT_DONE := "All scanned!"
const LASER_IDLE_COLOR := Color("b23b2a")
const LASER_SCANNING_COLOR := Color("ff5a3c")
const LASER_SCANNED_COLOR := Color("7bd13f")
const BAG_WIGGLE_SEC := 0.35
# How far the bag squashes and tilts when an item lands. Bigger looks like it falls over.
const BAG_SQUASH := 0.14
const BAG_TILT_RAD := 0.07
const BAG_SWINGS := 2.0

## Every grocery a round can pick from. Needs at least as many as there are items.
@export var grocery_textures: Array[Texture2D] = []

var _is_round_active := false
var _scanned_count := 0
var _bagged_count := 0
var _scan_elapsed_sec := 0.0
# The item now held over the scanner, or null.
var _scanning_item: GroceryItem
var _items: Array[GroceryItem] = []
var _bag_tween: Tween

@onready var _items_parent: Control = %Items
@onready var _shadows_parent: Control = %Shadows
@onready var _scan_zone: Control = %ScanZone
@onready var _laser: ColorRect = %Laser
@onready var _light: Polygon2D = %Light
@onready var _bag_back: TextureRect = %BagBack
@onready var _bag_front: TextureRect = %BagFront
@onready var _prompt_label: Label = %PromptLabel
@onready var _close_button: Button = %CloseButton


func _ready() -> void:
	for item: GroceryItem in _items_parent.get_children():
		_items.append(item)
		item.drag_started.connect(_on_item_picked_up)
		item.dragged.connect(_on_item_moved)
		item.dropped.connect(_on_item_dropped)
		item.packed.connect(_on_item_packed)
	_close_button.pressed.connect(_on_close_pressed)
	visibility_changed.connect(_on_visibility_changed)
	start()


func _process(delta: float) -> void:
	advance_scan(delta)


## Puts newly picked groceries on the counter and begins a new round.
func start() -> void:
	_is_round_active = true
	_scanned_count = 0
	_bagged_count = 0
	_pick_groceries()
	for item: GroceryItem in _items:
		item.reset()
		_set_down(item)
	_stop_scan()
	_stop_bag()
	_prompt_label.text = PROMPT_START


## Moves the scan forward by this much time, if an item is held over the scanner.
func advance_scan(seconds: float) -> void:
	if _scanning_item == null:
		return

	_scan_elapsed_sec += seconds
	if _scan_elapsed_sec >= SCAN_SEC:
		_finish_scan()


func get_items() -> Array[GroceryItem]:
	return _items


func get_scanned_count() -> int:
	return _scanned_count


func _pick_groceries() -> void:
	var choices := grocery_textures.duplicate()
	choices.shuffle()
	for index: int in _items.size():
		_items[index].texture = choices[index]


# Puts the item back in its place in the drawing order, so items at the front stay in front.
func _set_down(item: GroceryItem) -> void:
	_get_shadow(item).visible = true
	for index: int in _items.size():
		_items_parent.move_child(_items[index], index)


func _get_shadow(item: GroceryItem) -> TextureRect:
	return _shadows_parent.get_child(_items.find(item))


func _start_scan(item: GroceryItem) -> void:
	_scanning_item = item
	_scan_elapsed_sec = 0.0
	_shine(LASER_SCANNING_COLOR)
	_prompt_label.text = PROMPT_SCANNING


func _stop_scan() -> void:
	_scanning_item = null
	_scan_elapsed_sec = 0.0
	_light.visible = false
	_laser.color = LASER_IDLE_COLOR


func _finish_scan() -> void:
	var item := _scanning_item
	_stop_scan()
	_scanned_count += 1
	_shine(LASER_SCANNED_COLOR)
	_prompt_label.text = PROMPT_DONE if _scanned_count == _items.size() else PROMPT_SCANNED
	item.pack(_bag_back.get_global_rect())


func _shine(color: Color) -> void:
	_laser.color = color
	_light.modulate = color
	_light.visible = true


func _wiggle_bag() -> void:
	_stop_bag()
	_bag_tween = create_tween()
	_bag_tween.tween_method(_pose_bag, 0.0, 1.0, BAG_WIGGLE_SEC)


func _stop_bag() -> void:
	if _bag_tween != null:
		_bag_tween.kill()
	_pose_bag(1.0)


# Both pieces move as one bag: squashed hardest at 0, back at rest at 1.
func _pose_bag(progress: float) -> void:
	var strength := 1.0 - progress
	var swing := progress * BAG_SWINGS * TAU
	var squash := BAG_SQUASH * strength * cos(swing)
	for piece: TextureRect in [_bag_back, _bag_front]:
		piece.scale = Vector2(1.0 + squash, 1.0 - squash)
		piece.rotation = BAG_TILT_RAD * strength * sin(swing)


# A round that ended early must never send completed from an animation that was still playing.
func _stop_round() -> void:
	_is_round_active = false
	_stop_scan()
	_stop_bag()
	for item: GroceryItem in _items:
		item.stop()


func _on_item_picked_up(item: GroceryItem) -> void:
	_get_shadow(item).visible = false
	_on_item_moved(item)


func _on_item_moved(item: GroceryItem) -> void:
	if not _is_round_active:
		return

	var is_over_scanner := _scan_zone.get_global_rect().has_point(item.get_center())
	if is_over_scanner and _scanning_item == null:
		_start_scan(item)
	elif not is_over_scanner and _scanning_item == item:
		_stop_scan()
		_prompt_label.text = PROMPT_START


func _on_item_dropped(item: GroceryItem) -> void:
	if _scanning_item == item:
		_stop_scan()
		_prompt_label.text = PROMPT_TOO_SOON
	_set_down(item)
	item.return_home()


func _on_item_packed(_item: GroceryItem) -> void:
	if not _is_round_active:
		return

	_bagged_count += 1
	# The green light goes out as the item lands, unless the next item is already being scanned.
	if _scanning_item == null:
		_light.visible = false
	_wiggle_bag()
	if _bagged_count == _items.size():
		_bag_tween.tween_callback(_finish_round)


func _finish_round() -> void:
	_is_round_active = false
	completed.emit()


func _on_close_pressed() -> void:
	_stop_round()
	closed.emit()


func _on_visibility_changed() -> void:
	if not is_visible_in_tree():
		_stop_round()
