class_name LoadingScreen
extends Control

## Loading screen: flowing water, the floating lizard, and the next scene loading behind it.

## Sent when the next scene is loaded and min_time has passed.
signal scene_ready(scene: PackedScene)

enum Moves { WATER_FLOWS_NORTHEAST, LIZARD_GOES_NORTHEAST }

# Seconds until the floating motion repeats. Matches LOOP in water.gdshader.
const LOOP_SEC := 15.0
const TAIL_FRAMES := 64
const ART := Vector2(3120, 1440)
const RIPPLES := Vector2(1131, 301)  # top-left corner of the ripples in the art
const BODY := Vector2(1345, 605)  # top-left corner of the lizard frame in the art
const SHADOW := Vector2(42, 194)  # shadow position compared with the lizard
const WORDS_DRIFT := 0.6  # how much of the lizard's ride the words follow

## Scene to load. Leave empty to only play the animation.
@export_file("*.tscn") var next_scene := ""
@export var change_scene_when_ready := true
@export var min_time := 2.0  ## Shortest time on screen, in seconds.
@export var direction := Moves.LIZARD_GOES_NORTHEAST  ## Who travels up and to the right.
@export var tail_seconds := 2.0  ## Time for one full tail swing (64 frames).
## Hand-drawn ripples per second. Everything between them is filled in.
@export var ripple_speed := 2.0
@export var bob := 7.0  ## How far the lizard rides the swell, in art pixels. 0 keeps it still.

var _time := 0.0
var _done := false

@onready var art: Node2D = %Art
@onready var lizard: Sprite2D = %Lizard
@onready var ripples: Sprite2D = %Ripples
@onready var shadow: Sprite2D = %Shadow
@onready var water: Sprite2D = %Water
@onready var words: Control = %Words


func _ready() -> void:
	var heading := 1.0 if direction == Moves.LIZARD_GOES_NORTHEAST else -1.0
	water.material.set_shader_parameter("heading", heading)
	for node: Sprite2D in [ripples, shadow]:
		node.material.set_shader_parameter("drawings_per_second", ripple_speed)
	resized.connect(_fit)
	_fit()
	if next_scene != "":
		ResourceLoader.load_threaded_request(next_scene)


## Fill the screen on any phone shape, cropping a little instead of stretching.
func _fit() -> void:
	var s := maxf(size.x / ART.x, size.y / ART.y)
	art.scale = Vector2(s, s)
	art.position = (size - ART * s) * 0.5


func _process(delta: float) -> void:
	_time += delta
	lizard.frame = int(_time / tail_seconds * TAIL_FRAMES) % TAIL_FRAMES
	shadow.material.set_shader_parameter("body_frame", lizard.frame)
	ripples.material.set_shader_parameter("clock", _time)
	shadow.material.set_shader_parameter("clock", _time)
	var a := TAU * _time / LOOP_SEC
	var lift := (sin(a * 3.0) + 0.5 * sin(a * 2.0 + 1.0)) * bob / 1.5
	var side := sin(a * 2.0 + 0.6) * bob * 0.8
	var ride := Vector2(side, -lift)
	lizard.position = BODY + ride
	ripples.position = RIPPLES + ride
	shadow.position = RIPPLES + SHADOW + Vector2(side * 1.3, lift * 0.6)  # rises away from its shadow
	words.position = ride * WORDS_DRIFT
	if next_scene != "" and not _done:
		_check_loading()


func _check_loading() -> void:
	var status := ResourceLoader.load_threaded_get_status(next_scene)
	if status == ResourceLoader.THREAD_LOAD_LOADED and _time >= min_time:
		_done = true
		var scene: PackedScene = ResourceLoader.load_threaded_get(next_scene)
		scene_ready.emit(scene)
		if change_scene_when_ready:
			get_tree().change_scene_to_packed(scene)
	elif (
		status == ResourceLoader.THREAD_LOAD_FAILED
		or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
	):
		_done = true
		push_error("Loading screen could not load " + next_scene)
