class_name FarmRecordView
extends RecordView

const CARABAO_IDLE := preload(
	"res://assets/textures/workstations/farm/placeholder_farm_carabao_idle.svg"
)
const CARABAO_TALKING := preload(
	"res://assets/textures/workstations/farm/placeholder_farm_carabao_talking.svg"
)

@onready var _carabao: TextureRect = %Carabao
@onready var _speaker_label: Label = %SpeakerLabel
@onready var _account_tag: Label = %AccountTag
@onready var _body_label: Label = %BodyLabel


func show_record(record: Dictionary) -> void:
	_speaker_label.text = record.get("speaker_name", "Farm Carabao")
	_account_tag.text = record.get("account_kind", "")
	_body_label.text = record.get("body", "")
	_carabao.texture = CARABAO_TALKING if not _body_label.text.is_empty() else CARABAO_IDLE
