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

# Returns a message naming the first broken field, or "" when the situation is
# complete. A claim or text made only of spaces counts as empty.
static func find_problem(situation: SituationResource) -> String:
	if situation.claim.strip_edges().is_empty():
		return "No claim found"

	# A situation has exactly one segment per Segment value.
	if situation.segments.is_empty():
		return "No segments found"
	if situation.segments.size() != SituationSegmentResource.Segment.size():
		return "Incomplete segments"

	for i: int in range(situation.segments.size()):
		var segment: SituationSegmentResource = situation.segments[i]
		if segment == null:
			return "segment[" + str(i) + "] is missing"
		if segment.text.strip_edges().is_empty():
			return "segment[" + str(i) + "].text is empty"
		if segment.segment not in SituationSegmentResource.Segment.values():
			return "segment[" + str(i) + "].segment is not a real Segment"

	# A situation needs posts.
	if situation.posts.is_empty():
		return "No posts found"

	for i: int in range(situation.posts.size()):
		var post: PostResource = situation.posts[i]
		if post == null:
			return "post[" + str(i) + "] is missing"
		if post.source.strip_edges().is_empty():
			return "post[" + str(i) + "].source is empty"
		if post.posted_at.strip_edges().is_empty():
			return "post[" + str(i) + "].posted_at is empty"
		if post.text.strip_edges().is_empty():
			return "post[" + str(i) + "].text is empty"
		if post.segment not in SituationSegmentResource.Segment.values():
			return "post[" + str(i) + "].segment is not a real Segment"
		if post.factuality not in PostResource.Factuality.values():
			return "post[" + str(i) + "].factuality is not a real Factuality"
		if post.likes < 0:
			return "post[" + str(i) + "].likes is negative"

	return ""
