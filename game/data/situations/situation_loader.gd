class_name SituationLoader

## Loads a situation by its topic and checks every field before the match uses it.
## Only the host may call this: loaded posts carry their factuality.

# Must be known before the game runs.
const RESOURCE_DIR := "res://data/situations/resources/"

const COMMENTS_MIN := 3
const COMMENTS_MAX := 5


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

	var situation_path: String = RESOURCE_DIR + topic_id + "/" + situation_id + ".tres"
	if not ResourceLoader.exists(situation_path):
		push_error("Couldn't find file path " + situation_path)
		return null

	var situation: SituationResource = load(situation_path) as SituationResource
	if not situation:
		push_error(situation_path + ": file isn't a situation")
		return null

	var problem: String = validate_situation(situation)
	if not problem.is_empty():
		push_error(situation_path + ": " + problem)
		return null

	var situation_copy: SituationResource = situation.duplicate(true)
	for i: int in range(situation_copy.posts.size()):
		var post: PostResource = situation_copy.posts[i]
		if String(post.id).strip_edges().is_empty():
			post.id = StringName("post_%03d" % (i + 1))

	return situation_copy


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

	# Positions count from 0, as the Inspector numbers the arrays.
	for i: int in range(situation.posts.size()):
		var post: PostResource = situation.posts[i]
		if post == null:
			return "posts[" + str(i) + "] is missing"
		if post.source.strip_edges().is_empty():
			return "posts[" + str(i) + "].source is empty"
		if post.posted_at.strip_edges().is_empty():
			return "posts[" + str(i) + "].posted_at is empty"
		if post.text.strip_edges().is_empty():
			return "posts[" + str(i) + "].text is empty"
		if post.segment not in SituationSegmentResource.Segment.values():
			return "posts[" + str(i) + "].segment is not a real Segment"
		if post.factuality not in PostResource.Factuality.values():
			return "posts[" + str(i) + "].factuality is not a real Factuality"
		if post.likes < 0:
			return "posts[" + str(i) + "].likes is negative"
		if post.shares < 0:
			return "posts[" + str(i) + "].shares is negative"

		var comments_problem: String = _validate_comments(post.comments)
		if not comments_problem.is_empty():
			return "posts[" + str(i) + "]." + comments_problem

	return ""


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
