class_name Farm
extends Workstation

const RECORD_VIEW_SCENE := preload(
	"res://debug/test_scenes/workstation_shell/farm_record_view.tscn"
)

const FARM_MINIGAME_SCENE := preload(
	"res://debug/test_scenes/workstation_shell/farm_minigame.tscn"
)
const FARM_ICON := preload("res://assets/textures/workstations/farm/placeholder_farm_icon.svg")

const FARM_BACKDROP := preload(
	"res://assets/textures/workstations/farm/placeholder_farm_backdrop.svg"
)

var _post_id: StringName

@onready var _shell: WorkstationShell = %WorkstationShell
@onready var _minigame_screen: MinigameScreen = %MinigameScreen


func _ready() -> void:
	_shell.close_pressed.connect(cancel_check)
	_shell.verdict_pressed.connect(give_verdict)
	_shell.tear_pressed.connect(_on_tear_pressed)
	_shell.check_again_pressed.connect(_on_check_again_pressed)

	_minigame_screen.close_pressed.connect(cancel_check)
	_minigame_screen.activity_completed.connect(finish_activity)


func open_activity(_post_label: String) -> void:
	_shell.close()
	var minigame: WorkstationMinigame = FARM_MINIGAME_SCENE.instantiate()
	_minigame_screen.open(minigame)


func show_investigation(investigation_dict: Dictionary) -> void:
	_minigame_screen.close()

	_post_id = investigation_dict["post_id"]
	_shell.open(resource.display_name, FARM_ICON, FARM_BACKDROP)
	_shell.show_post(_find_post(_post_id))

	var phase: WorkstationInvestigation.Phase = investigation_dict["phase"]

	match phase:
		WorkstationInvestigation.Phase.RECORD_REVEALED:
			var view: FarmRecordView = RECORD_VIEW_SCENE.instantiate()
			_shell.show_record(resource.workstation_id, view)
			view.show_record(investigation_dict["record"])
		WorkstationInvestigation.Phase.MINIGAME:
			pass
		WorkstationInvestigation.Phase.NOTHING:
			_shell.show_nothing()
		WorkstationInvestigation.Phase.RECORD_TORN:
			_shell.show_torn(resource.workstation_id, "", true)


func show_verdict_result(
	verdict: VerdictState.Verdict, is_correct: bool, is_voted_out: bool
) -> void:
	_shell.show_verdict_result(verdict, is_correct, is_voted_out)


func close_activity() -> void:
	_minigame_screen.close_animated()
	_shell.close_animated()


func show_refusal(message: String) -> void:
	_shell.show_notice(message)


func show_power(_is_power_out: bool) -> void:
	_shell.show_brownout(_is_power_out and resource.requires_power())


func show_tear_feedback(message: String) -> void:
	_shell.show_tear_feedback(message)


func _on_tear_pressed() -> void:
	request_tear()


func _on_check_again_pressed() -> void:
	request_check(_post_id)
