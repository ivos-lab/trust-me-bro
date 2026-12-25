class_name FeedPost

## Public landed post shown in the feed on every phone.
## Never holds factuality by construction.

const _REQUIRED_KEYS: Array[String] = [
	"id",
	"source",
	"text",
	"posted_at",
	"likes",
	"shares",
	"comments",
	"landed_at_sec",
]

var id := &""
var source := ""
var text := ""
var posted_at := ""
var likes := 0
var shares := 0
var comments: Array[CommentResource] = []
var landed_at_sec := 0.0


static func from_resource(post: PostResource, landed_at: float) -> FeedPost:
	if post == null or String(post.id).strip_edges().is_empty():
		return null
	return FeedPost.new(
		post.id,
		post.source,
		post.text,
		post.posted_at,
		post.likes,
		landed_at,
		post.shares,
		post.comments
	)


static func from_dict(data: Dictionary) -> FeedPost:
	for key: String in _REQUIRED_KEYS:
		if not data.has(key):
			return null

	var raw_id: Variant = data["id"]
	if not (raw_id is String or raw_id is StringName):
		return null
	var id_text := String(raw_id)
	if id_text.strip_edges().is_empty():
		return null

	var raw_source: Variant = data["source"]
	var raw_text: Variant = data["text"]
	var raw_posted_at: Variant = data["posted_at"]
	var raw_likes: Variant = data["likes"]
	var raw_shares: Variant = data["shares"]
	var raw_landed: Variant = data["landed_at_sec"]

	var strings_valid := raw_source is String and raw_text is String and raw_posted_at is String
	var numbers_valid := (
		_is_finite_number(raw_likes)
		and _is_finite_number(raw_shares)
		and _is_finite_number(raw_landed)
	)
	if not (strings_valid and numbers_valid):
		return null

	var parsed_comments: Array[CommentResource] = []
	if not _try_parse_comments(data["comments"], parsed_comments):
		return null

	return FeedPost.new(
		StringName(id_text),
		String(raw_source),
		String(raw_text),
		String(raw_posted_at),
		int(raw_likes),
		float(raw_landed),
		int(raw_shares),
		parsed_comments
	)


static func _is_finite_number(value: Variant) -> bool:
	if not (value is int or value is float):
		return false
	return is_finite(float(value))


static func _clone_comments(source_comments: Array[CommentResource]) -> Array[CommentResource]:
	var cloned: Array[CommentResource] = []
	for entry: CommentResource in source_comments:
		if entry == null:
			continue
		var copy := CommentResource.new()
		copy.commenter = entry.commenter
		copy.text = entry.text
		cloned.append(copy)
	return cloned


static func _try_parse_comments(
	raw_comments: Variant, out_comments: Array[CommentResource]
) -> bool:
	if not (raw_comments is Array):
		return false
	for item: Variant in raw_comments:
		if not (item is Dictionary):
			return false
		var entry: Dictionary = item
		if not entry.has("commenter") or not entry.has("text"):
			return false
		var raw_commenter: Variant = entry["commenter"]
		var raw_text: Variant = entry["text"]
		if not (raw_commenter is String and raw_text is String):
			return false
		var commenter_text := String(raw_commenter)
		var comment_body := String(raw_text)
		if commenter_text.strip_edges().is_empty() or comment_body.strip_edges().is_empty():
			return false
		var comment := CommentResource.new()
		comment.commenter = commenter_text
		comment.text = comment_body
		out_comments.append(comment)
	return true


func _init(
	p_id: StringName = &"",
	p_source: String = "",
	p_text: String = "",
	p_posted_at: String = "",
	p_likes: int = 0,
	p_landed_at_sec: float = 0.0,
	p_shares: int = 0,
	p_comments: Array[CommentResource] = []
) -> void:
	id = p_id
	source = p_source
	text = p_text
	posted_at = p_posted_at
	likes = p_likes
	landed_at_sec = p_landed_at_sec
	shares = p_shares
	comments = _clone_comments(p_comments)


func to_dict() -> Dictionary:
	var serialized_comments: Array[Dictionary] = []
	for comment: CommentResource in comments:
		if comment == null:
			continue
		serialized_comments.append({"commenter": comment.commenter, "text": comment.text})
	return {
		"id": String(id),
		"source": source,
		"text": text,
		"posted_at": posted_at,
		"likes": likes,
		"shares": shares,
		"comments": serialized_comments,
		"landed_at_sec": landed_at_sec,
	}


func to_post_option(is_saved: bool = false) -> PostOption:
	var label := '%s: "%s"' % [source, text]
	return PostOption.new(id, label, is_saved)
