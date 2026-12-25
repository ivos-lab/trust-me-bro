class_name SituationLoader

## Loads a situation by its topic and checks every field before the match uses it.
## Only the host may call this: loaded posts carry their factuality.

# Must be known before the game runs.
const RESOURCE_DIR := "res://data/situations/resources/"

const COMMENTS_MIN := 3
const COMMENTS_MAX := 5

# Folders of record files, inside a folder named after the situation file.
const RECORDS_DIR := "records/"
const PLANTED_FAKE_RECORDS_DIR := "planted_fake_records/"

const POST_ID_PREFIX := "post"
# Every id has the same number of digits, so none stands out.
const ID_DIGIT_COUNT := 3


# List of all situation ids inside topic folder
static func list_situation_ids(topic_id: StringName) -> Array[StringName]:
	var situation_ids: Array[StringName] = []
	var topic_dir: String = RESOURCE_DIR + topic_id + "/"
	for situation: String in ResourceLoader.list_directory(topic_dir):
		if situation.get_extension() == "tres":
			situation_ids.append(StringName(situation.get_basename()))
	return situation_ids


# Pick a random situation
static func pick_situation_id(topic_id: StringName) -> StringName:
	var situations: Array[StringName] = list_situation_ids(topic_id)
	if situations.is_empty():
		push_error("No situation found")
		return &""
	var situation_id: StringName = situations.pick_random()
	return situation_id


# Returns null, after pushing an error that names the file, when the file is
# missing, is not a situation, or has a broken field.
static func load_situation(topic_id: StringName) -> SituationResource:
	var situation_id: StringName = pick_situation_id(topic_id)
	if situation_id.is_empty():
		return null
	return load_situation_by_id(topic_id, situation_id)


static func load_situation_by_id(
	topic_id: StringName, situation_id: StringName
) -> SituationResource:
	if topic_id.is_empty() or situation_id.is_empty():
		return null

	return load_situation_file(RESOURCE_DIR + topic_id + "/" + situation_id + ".tres")


# Loads one situation with its records. Returns null as load_situation() does.
static func load_situation_file(situation_path: String) -> SituationResource:
	if not ResourceLoader.exists(situation_path):
		push_error("Couldn't find file path " + situation_path)
		return null

	var authored: SituationResource = load(situation_path) as SituationResource
	if not authored:
		push_error(situation_path + ": file isn't a situation")
		return null

	# Godot shares one loaded situation between matches, so records go on a copy.
	var situation: SituationResource = authored.duplicate(true)
	var situation_dir: String = situation_path.get_basename() + "/"
	var problem: String = _load_records(situation_dir + RECORDS_DIR, situation.records)
	if problem.is_empty():
		problem = _load_records(
			situation_dir + PLANTED_FAKE_RECORDS_DIR, situation.planted_fake_records
		)
	if problem.is_empty():
		problem = validate_situation(situation)
	if not problem.is_empty():
		push_error(situation_path + ": " + problem)
		return null

	return situation


# Returns a message naming the first broken field, or "" when the situation is
# complete. A claim or text made only of spaces counts as empty.
static func validate_situation(situation: SituationResource) -> String:
	if situation.claim.strip_edges().is_empty():
		return "claim is empty"

	# A situation has exactly one segment per Segment value.
	if situation.segments.size() != SituationSegmentResource.Segment.size():
		return (
			"segments has "
			+ str(situation.segments.size())
			+ " items, expected "
			+ str(SituationSegmentResource.Segment.size())
		)

	for i: int in range(situation.segments.size()):
		var segment: SituationSegmentResource = situation.segments[i]
		if segment == null:
			return "segments[" + str(i) + "] is missing"
		if segment.text.strip_edges().is_empty():
			return "segments[" + str(i) + "].text is empty"
		if segment.segment not in SituationSegmentResource.Segment.values():
			return "segments[" + str(i) + "].segment is not a real Segment"

	# A situation needs posts.
	if situation.posts.is_empty():
		return "posts empty"

	var used_post_ids: Dictionary[StringName, bool] = {}
	var problem: String = _validate_posts(situation.posts, "posts", used_post_ids)
	if problem.is_empty():
		problem = _validate_posts(situation.peddler_fakes, "peddler_fakes", used_post_ids)
	if problem.is_empty():
		problem = _validate_peddler_fakes_are_false(situation.peddler_fakes)

	var used_record_ids: Dictionary[StringName, bool] = {}
	if problem.is_empty():
		problem = _validate_records(situation.records, "records", used_post_ids, used_record_ids)
	if problem.is_empty():
		problem = _validate_records(
			situation.planted_fake_records, "planted_fake_records", used_post_ids, used_record_ids
		)
	return problem


# Factuality never goes in here: this is the only shape of a post that may be
# sent to other players' phones.
static func to_safe_post(post: PostResource) -> Dictionary:
	var comments: Array[Dictionary] = []
	for comment: CommentResource in post.comments:
		(
			comments
			. append(
				{
					"commenter": comment.commenter,
					"text": comment.text,
				}
			)
		)

	return {
		"id": String(post.id),
		"source": post.source,
		"posted_at": post.posted_at,
		"segment": post.segment,
		"text": post.text,
		"likes": post.likes,
		"shares": post.shares,
		"comments": comments,
	}


# Returns a message naming the first broken comment field, or "" when every
# comment is complete. A name or text made only of spaces counts as empty.
static func _validate_comments(comments: Array[CommentResource]) -> String:
	if comments.size() < COMMENTS_MIN or comments.size() > COMMENTS_MAX:
		return (
			"comments has "
			+ str(comments.size())
			+ " items, expected "
			+ str(COMMENTS_MIN)
			+ " to "
			+ str(COMMENTS_MAX)
		)

	for i: int in range(comments.size()):
		var comment: CommentResource = comments[i]
		if comment == null:
			return "comments[" + str(i) + "] is missing"
		if comment.commenter.strip_edges().is_empty():
			return "comments[" + str(i) + "].commenter is empty"
		if comment.text.strip_edges().is_empty():
			return "comments[" + str(i) + "].text is empty"

	return ""


# Adds every record file under a folder to loaded_records, in name order. A missing folder
# means no records. Returns a message naming the first file that isn't a record, or "".
static func _load_records(
	dir_path: String, loaded_records: Array[WorkstationRecordResource]
) -> String:
	var entries: PackedStringArray = ResourceLoader.list_directory(dir_path)
	entries.sort()
	for entry: String in entries:
		var path: String = dir_path + entry
		if entry.ends_with("/"):
			var problem: String = _load_records(path, loaded_records)
			if not problem.is_empty():
				return problem
		elif entry.get_extension() == "tres":
			var record: WorkstationRecordResource = load(path) as WorkstationRecordResource
			if record == null:
				return path + " isn't a workstation record"
			loaded_records.append(record)
	return ""


# Returns a message naming the first broken post field, or "". Adds each post's id to used_ids.
# Positions count from 0, as the Inspector numbers the arrays.
static func _validate_posts(
	posts: Array[PostResource], array_name: String, used_ids: Dictionary[StringName, bool]
) -> String:
	for i: int in range(posts.size()):
		var post_name: String = array_name + "[" + str(i) + "]"
		var post: PostResource = posts[i]
		if post == null:
			return post_name + " is missing"

		var problem: String = _find_id_problem(post.id, POST_ID_PREFIX, used_ids)
		if problem.is_empty():
			problem = _find_post_problem(post)
		if not problem.is_empty():
			return post_name + "." + problem
	return ""


static func _find_post_problem(post: PostResource) -> String:
	if post.source.strip_edges().is_empty():
		return "source is empty"
	if post.posted_at.strip_edges().is_empty():
		return "posted_at is empty"
	if post.text.strip_edges().is_empty():
		return "text is empty"
	if post.segment not in SituationSegmentResource.Segment.values():
		return "segment is not a real Segment"
	if post.factuality not in PostResource.Factuality.values():
		return "factuality is not a real Factuality"
	if post.likes < 0:
		return "likes is negative"
	if post.shares < 0:
		return "shares is negative"
	return _validate_comments(post.comments)


static func _validate_peddler_fakes_are_false(peddler_fakes: Array[PostResource]) -> String:
	for i: int in range(peddler_fakes.size()):
		if peddler_fakes[i].factuality != PostResource.Factuality.FALSE:
			return "peddler_fakes[" + str(i) + "].factuality is not FALSE"
	return ""


# Returns a message naming the first broken record's file and field, or "".
# used_record_ids is shared by both record arrays, so an id is never used twice.
static func _validate_records(
	records: Array[WorkstationRecordResource],
	array_name: String,
	post_ids: Dictionary[StringName, bool],
	used_record_ids: Dictionary[StringName, bool]
) -> String:
	for i: int in range(records.size()):
		var record: WorkstationRecordResource = records[i]
		var record_name: String = array_name + "[" + str(i) + "]"
		if record == null:
			return record_name + " is missing"
		if not record.resource_path.is_empty():
			record_name = record.resource_path

		var problem: String = _find_record_problem(record, post_ids, used_record_ids)
		if not problem.is_empty():
			return record_name + ": " + problem
	return ""


static func _find_record_problem(
	record: WorkstationRecordResource,
	post_ids: Dictionary[StringName, bool],
	used_record_ids: Dictionary[StringName, bool]
) -> String:
	if record.workstation_id not in WorkstationIds.ALL:
		return "workstation_id '" + record.workstation_id + "' is not a real workstation"

	var problem: String = _find_id_problem(record.id, record.workstation_id, used_record_ids)
	if not problem.is_empty():
		return problem

	if record.body.strip_edges().is_empty():
		return "body is empty"

	if record.related_post_ids.is_empty():
		return "related_post_ids is empty"
	for i: int in range(record.related_post_ids.size()):
		var post_id: StringName = record.related_post_ids[i]
		var item_name: String = "related_post_ids[" + str(i) + "] '" + post_id + "'"
		if not post_ids.has(post_id):
			return item_name + " is not a post in this situation"
		if record.related_post_ids.find(post_id) != i:
			return item_name + " is listed twice"

	return record.find_problem()


# Checks that an id reads <prefix>_<number> and is new, then adds it to used_ids.
static func _find_id_problem(
	id: StringName, prefix: String, used_ids: Dictionary[StringName, bool]
) -> String:
	if id.is_empty():
		return "id is empty"

	var digits: String = id.trim_prefix(prefix + "_")
	var has_only_digits: bool = digits.lstrip("0123456789").is_empty()
	if not id.begins_with(prefix + "_") or digits.length() != ID_DIGIT_COUNT or not has_only_digits:
		return "id '" + id + "' is not " + prefix + "_ and " + str(ID_DIGIT_COUNT) + " digits"
	if used_ids.has(id):
		return "id '" + id + "' is used twice"

	used_ids[id] = true
	return ""
