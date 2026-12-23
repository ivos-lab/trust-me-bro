class_name LostAndFoundMatch
extends Node2D

## Puts one Lost and Found in a debug build's match, with mock records.
##
## Match loads this by path. It stands in for the level's workstations and the situation's records.

const WORKSTATION_ID := &"lost_and_found"


## Creates one genuine record for each post. Every phone creates the same ones with the same IDs,
## as real record files would, so checks survive a host handover.
func create_mock_records(posts: Array[PostResource]) -> Array[WorkstationRecordResource]:
	var records: Array[WorkstationRecordResource] = []
	for i: int in range(posts.size()):
		var record := LostAndFoundRecordResource.new()
		record.id = StringName("%s_%03d" % [WORKSTATION_ID, i + 1])
		record.workstation_id = WORKSTATION_ID
		record.related_post_ids = [posts[i].id]
		record.title = "Mock record %d" % (i + 1)
		record.body = "A stand-in for a real record about %s's post." % posts[i].source
		record.item_name = "Mock item %d" % (i + 1)
		record.found_at = "Town plaza"
		record.logged_at = "June 20, 8:40 AM"
		records.append(record)
	return records
