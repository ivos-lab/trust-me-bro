class_name GroundPiece
extends Sprite2D

## One piece of the painted ground. Its picture is in memory only while it is near this screen.
## The scene names the picture by path, because a scene that holds a picture never lets it go.

# How far outside the screen a piece starts loading. A player walks this far in 0.67 seconds.
const LOAD_DISTANCE_PX := 200.0
# Farther than loading, so walking back and forth over a border does not reload a piece.
const RELEASE_DISTANCE_PX := 400.0

@export_file("*.png") var picture_path := ""

var _is_loading := false
var _has_failed := false


func _ready() -> void:
	# Runs after the camera has moved, so a piece checks the view that is about to be drawn.
	process_priority = 1


func _process(_delta: float) -> void:
	# The part of the world on this screen, measured from this piece's corner.
	var view := get_global_transform_with_canvas().affine_inverse() * get_viewport_rect()
	var area := Rect2(Vector2.ZERO, region_rect.size)

	if not view.grow(RELEASE_DISTANCE_PX).intersects(area):
		_release()
	elif view.grow(LOAD_DISTANCE_PX).intersects(area):
		_start_loading()

	# A piece already on screen waits for its picture. A short pause is better than blank ground.
	if _is_loading and (view.intersects(area) or _is_load_finished()):
		_finish_loading()


# Godot keeps a requested picture until someone collects it, so collect it before leaving.
func _exit_tree() -> void:
	if _is_loading:
		_finish_loading()


func _start_loading() -> void:
	if texture != null or _is_loading or _has_failed:
		return
	ResourceLoader.load_threaded_request(picture_path)
	_is_loading = true


func _is_load_finished() -> bool:
	var status := ResourceLoader.load_threaded_get_status(picture_path)
	return status != ResourceLoader.THREAD_LOAD_IN_PROGRESS


# Waits here if the picture is still loading.
func _finish_loading() -> void:
	_is_loading = false
	texture = ResourceLoader.load_threaded_get(picture_path) as Texture2D
	if texture == null:
		_has_failed = true
		push_error("Ground piece could not load " + picture_path)


# A failed piece may try again the next time the player comes near.
func _release() -> void:
	texture = null
	_has_failed = false
