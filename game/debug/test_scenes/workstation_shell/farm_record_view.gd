class_name FarmRecordView
extends RecordView

const CARABAO_IDLE := preload(
	"res://assets/textures/workstations/farm/placeholder_farm_carabao_idle.svg"
)
const CARABAO_TALKING := preload(
	"res://assets/textures/workstations/farm/placeholder_farm_carabao_talking.svg"
)

const POOF_COLOR := Color(1.0, 0.972549, 0.909804, 1.0)
const POOF_STEP_SEC := 0.065
const HOP_SEC := 0.1
const RUN_DISTANCE_PX := 760.0
const RUN_STEP_COUNT := 6
const RUN_STEP_SEC := 0.07
const RUN_BOUNCE_PX := 22.0
const RUN_TILT_DEG := 10.0

@onready var _carabao: TextureRect = %Carabao
@onready var _speech_bubble: Control = %SpeechBubble
@onready var _speaker_label: Label = %SpeakerLabel
@onready var _account_tag: Label = %AccountTag
@onready var _body_label: Label = %BodyLabel


func show_record(record: Dictionary) -> void:
	_speaker_label.text = record.get("speaker_name", "Farm Carabao")
	_account_tag.text = record.get("account_kind", "")
	_body_label.text = record.get("body", "")
	_carabao.texture = CARABAO_TALKING if not _body_label.text.is_empty() else CARABAO_IDLE


## Debug torn animation: the speech bubble poofs away, then the carabao runs off left or right.
func play_tear_animation() -> Tween:
	var direction := -1.0 if randf() < 0.5 else 1.0
	_speech_bubble.offset_transform_enabled = true
	_speech_bubble.offset_transform_pivot_ratio = UiMotion.PIVOT_MIDDLE
	_carabao.offset_transform_enabled = true
	_carabao.offset_transform_pivot_ratio = UiMotion.PIVOT_BOTTOM

	var tween := create_tween()

	# Beat 1: Bubble swells slightly, then poofs into flat cream clouds.
	tween.tween_callback(_set_pose.bind(_speech_bubble, Vector2.ZERO, Vector2(1.1, 1.1), -3.0))
	tween.tween_interval(POOF_STEP_SEC)
	tween.tween_callback(_spawn_poof_at.bind(_speech_bubble.get_global_rect().get_center()))
	tween.tween_callback(_set_pose.bind(_speech_bubble, Vector2.ZERO, Vector2(0.45, 0.45), 4.0))
	tween.tween_callback(_carabao.set_texture.bind(CARABAO_IDLE))
	tween.tween_interval(POOF_STEP_SEC)
	tween.tween_callback(_speech_bubble.hide)

	# Beat 2: Quick startled hop.
	tween.tween_callback(
		_set_pose.bind(_carabao, Vector2(0.0, -RUN_BOUNCE_PX), Vector2(0.92, 1.1), 0.0)
	)
	tween.tween_interval(HOP_SEC)

	# Beat 3: Bouncy gallop off-screen left or right.
	for step_index: int in range(1, RUN_STEP_COUNT + 1):
		var progress := float(step_index) / float(RUN_STEP_COUNT)
		var x_offset := direction * RUN_DISTANCE_PX * progress
		var y_offset := -RUN_BOUNCE_PX if step_index % 2 == 1 else 0.0
		var tilt := (RUN_TILT_DEG if step_index % 2 == 1 else -RUN_TILT_DEG) * direction
		var pose_scale := Vector2(1.06, 0.94) if step_index % 2 == 0 else Vector2(0.95, 1.07)
		tween.tween_callback(
			_set_pose.bind(_carabao, Vector2(x_offset, y_offset), pose_scale, tilt)
		)
		tween.tween_interval(RUN_STEP_SEC)

	tween.tween_callback(_carabao.hide)
	return tween


func _spawn_poof_at(global_center: Vector2) -> void:
	var local_center := get_global_transform().affine_inverse() * global_center
	var puffs: Array[Vector2] = [
		Vector2(-68, -28),
		Vector2(0, -56),
		Vector2(72, -24),
		Vector2(-52, 42),
		Vector2(56, 46),
		Vector2(0, 4),
	]
	var radii: Array[float] = [44.0, 52.0, 46.0, 40.0, 42.0, 62.0]
	var puff_root := Node2D.new()
	puff_root.position = local_center
	add_child(puff_root)

	var puff_tween := puff_root.create_tween().set_parallel()
	for index: int in range(puffs.size()):
		var puff := _make_circle_polygon(radii[index])
		puff.position = puffs[index] * 0.45
		puff_root.add_child(puff)
		(
			puff_tween
			. tween_property(puff, ^"position", puffs[index] * 1.45, POOF_STEP_SEC * 4.0)
			. set_trans(Tween.TRANS_QUAD)
			. set_ease(Tween.EASE_OUT)
		)
		(
			puff_tween
			. tween_property(puff, ^"scale", Vector2.ZERO, POOF_STEP_SEC * 4.0)
			. set_trans(Tween.TRANS_QUAD)
			. set_ease(Tween.EASE_IN)
		)
	puff_tween.chain().tween_callback(puff_root.queue_free)


func _make_circle_polygon(radius: float) -> Polygon2D:
	var points := PackedVector2Array()
	var sides := 10
	for index: int in range(sides):
		var angle := TAU * float(index) / float(sides)
		points.append(Vector2(cos(angle), sin(angle)) * radius)
	var polygon := Polygon2D.new()
	polygon.polygon = points
	polygon.color = POOF_COLOR
	return polygon


func _set_pose(control: Control, offset: Vector2, pose_scale: Vector2, tilt_degrees: float) -> void:
	control.offset_transform_position = offset
	control.offset_transform_scale = pose_scale
	control.offset_transform_rotation = deg_to_rad(tilt_degrees)
