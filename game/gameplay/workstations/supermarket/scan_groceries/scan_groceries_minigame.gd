class_name ScanGroceriesMinigame
extends Control

## The Supermarket's scanning activity: hold every grocery on the scanner until it is scanned.
##
## Letting go too early only sends that item home. Finishing says nothing about the post.

signal completed
signal closed

# Long enough that an impatient player lets go too early, short enough for three items.
const SCAN_SEC := 1.0
const PROMPT_START := "Drag each item to the scanner"
const PROMPT_SCANNING := "Hold it there..."
const PROMPT_TOO_SOON := "Too soon! Hold it until it's scanned"
const PROMPT_SCANNED := "Scanned! Next item"
const PROMPT_DONE := "All scanned!"
const LASER_IDLE_COLOR := Color("b23b2a")
const LASER_SCANNING_COLOR := Color("ff5a3c")
const LASER_SCANNED_COLOR := Color("7bd13f")

var _is_round_active := false
var _scanned_count := 0
var _scan_elapsed_sec := 0.0
# The item now held over the scanner, or null.
var _scanning_item: GroceryItem
var _items: Array[GroceryItem] = []

@onready var _items_parent: Control = %Items
@onready var _scan_zone: Control = %ScanZone
@onready var _laser: ColorRect = %Laser
@onready var _scan_bar: ProgressBar = %ScanBar
@onready var _bag: TextureRect = %Bag
@onready var _count_label: Label = %CountLabel
@onready var _prompt_label: Label = %PromptLabel
@onready var _close_button: TextureButton = %CloseButton


func _ready() -> void:
	for item: GroceryItem in _items_parent.get_children():
		_items.append(item)
		item.drag_started.connect(_on_item_moved)
		item.dragged.connect(_on_item_moved)
		item.dropped.connect(_on_item_dropped)
		item.packed.connect(_on_item_packed)
	_scan_bar.max_value = SCAN_SEC
	_close_button.pressed.connect(_on_close_pressed)
	visibility_changed.connect(_on_visibility_changed)
	start()


func _process(delta: float) -> void:
	advance_scan(delta)


## Puts every item back on the counter and begins a new round.
func start() -> void:
	_is_round_active = true
	_scanned_count = 0
	for item: GroceryItem in _items:
		item.reset()
	_stop_scan()
	_update_count()
	_prompt_label.text = PROMPT_START


## Moves the scan forward by this much time, if an item is held over the scanner.
func advance_scan(seconds: float) -> void:
	if _scanning_item == null:
		return

	_scan_elapsed_sec += seconds
	_scan_bar.value = _scan_elapsed_sec
	if _scan_elapsed_sec >= SCAN_SEC:
		_finish_scan()


func get_items() -> Array[GroceryItem]:
	return _items


func get_scanned_count() -> int:
	return _scanned_count


func _start_scan(item: GroceryItem) -> void:
	_scanning_item = item
	_scan_elapsed_sec = 0.0
	_scan_bar.value = 0.0
	_scan_bar.visible = true
	_laser.color = LASER_SCANNING_COLOR
	_prompt_label.text = PROMPT_SCANNING


func _stop_scan() -> void:
	_scanning_item = null
	_scan_elapsed_sec = 0.0
	_scan_bar.visible = false
	_laser.color = LASER_IDLE_COLOR


func _finish_scan() -> void:
	var item := _scanning_item
	_stop_scan()
	_scanned_count += 1
	_update_count()
	_laser.color = LASER_SCANNED_COLOR
	_prompt_label.text = PROMPT_DONE if _scanned_count == _items.size() else PROMPT_SCANNED
	item.pack(_bag.get_global_rect().get_center())


# A round that ended early must never send completed from an animation that was still playing.
func _stop_round() -> void:
	_is_round_active = false
	_stop_scan()
	for item: GroceryItem in _items:
		item.stop()


func _update_count() -> void:
	_count_label.text = "%d/%d" % [_scanned_count, _items.size()]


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
	item.return_home()


func _on_item_packed(_item: GroceryItem) -> void:
	if not _is_round_active or not _items.all(_is_item_in_bag):
		return

	_is_round_active = false
	completed.emit()


func _is_item_in_bag(item: GroceryItem) -> bool:
	return item.is_packed() and is_zero_approx(item.modulate.a)


func _on_close_pressed() -> void:
	_stop_round()
	closed.emit()


func _on_visibility_changed() -> void:
	if not is_visible_in_tree():
		_stop_round()
