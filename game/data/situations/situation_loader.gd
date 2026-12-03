class_name SituationLoader

const RESOURCE_DIR := "res://data/situations/resources/"


static func load_situation(id: StringName) -> SituationResource:
	var situation_path: String = RESOURCE_DIR + id + ".tres"
	
	if not ResourceLoader.exists(situation_path):
		push_error("Couldn't find file path " + situation_path)
		return null
		
	var situation: SituationResource = load(situation_path) as SituationResource
	if not situation:
		push_error("File isn't a situation")
		return null
	else:
		return situation
