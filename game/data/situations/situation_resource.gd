class_name SituationResource
extends Resource

## A complete situation with its claim, 5W1H segments, posts, and workstation records.

@export var claim: String  # There's a virus outbreak etch
@export var segments: Array[SituationSegmentResource]
@export var posts: Array[PostResource]
## Host only. False posts the Peddler can upload. They are not in the feed at match start.
@export var peddler_fakes: Array[PostResource]

# Host only. SituationLoader fills both from the record files beside the situation, so the
# situation file never lists them. No fake record is active at match start.
var records: Array[WorkstationRecordResource] = []
var planted_fake_records: Array[WorkstationRecordResource] = []


## Returns every genuine record for this post at this workstation, or an empty array.
func get_records(
	workstation_id: StringName, post: PostResource
) -> Array[WorkstationRecordResource]:
	return _filter_records(records, workstation_id, post)


## Returns every fake record the Peddler could plant for this post at this workstation,
## or an empty array.
func get_planted_fake_records(
	workstation_id: StringName, post: PostResource
) -> Array[WorkstationRecordResource]:
	return _filter_records(planted_fake_records, workstation_id, post)


func _filter_records(
	candidates: Array[WorkstationRecordResource], workstation_id: StringName, post: PostResource
) -> Array[WorkstationRecordResource]:
	var matches: Array[WorkstationRecordResource] = []
	for record: WorkstationRecordResource in candidates:
		if record.workstation_id == workstation_id and record.is_about(post):
			matches.append(record)
	return matches
