class_name SituationLoader

# Loads a situation by its id and checks every field before the match uses it.
# Only the host may call this: loaded posts carry their factuality.

const RESOURCE_DIR := "res://data/situations/resources/"

# List of all situation ids inside resource folder
static func list_situation_ids() -> Array[StringName]:
	var ids: Array[StringName]= []
	for resource:String in ResourceLoader.list_directory(RESOURCE_DIR):
		ids.append(StringName(resource.get_basename()))
	return ids

# Returns null, after pushing an error that names the file, when the file is
# missing, is not a situation, or has a broken field.
static func load_situation(id: StringName) -> SituationResource:
	var situation_path: String = RESOURCE_DIR + id + ".tres"

	if not ResourceLoader.exists(situation_path):
		push_error("Couldn't find file path " + situation_path)
		return null

	var situation: SituationResource = load(situation_path) as SituationResource
	if not situation:
		push_error(situation_path + ": file isn't a situation")
		return null

	var problem: String = find_problem(situation)
	if not problem.is_empty():
		push_error(situation_path + ": " + problem)
		return null

	return situation
	
# Returns a message naming the first broken field, or "" when the situation is
# complete. A claim or text made only of spaces counts as empty.
static func find_problem(situation: SituationResource) -> String:
	if situation.claim.strip_edges().is_empty():
		return "claim is empty"

	# A situation has exactly one segment per Segment value.
	if situation.segments.size() != SituationSegmentResource.Segment.size():
		return "segments has " + str(situation.segments.size()) + " items, expected " + str(SituationSegmentResource.Segment.size())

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

	return ""

# Factuality never goes in here: this is the only shape of a post that may be
# sent to other players' phones.
static func to_safe_post(post: PostResource) -> Dictionary:
	return {
		"source": post.source,
		"posted_at": post.posted_at,
		"segment": post.segment,
		"text": post.text,
		"likes": post.likes,
	}
