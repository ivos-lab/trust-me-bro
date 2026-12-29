class_name FeedState

## Public landed posts for one match, kept on every phone.

var _posts: Array[FeedPost] = []
var _posts_by_id: Dictionary[StringName, FeedPost] = {}


func add_post(post: FeedPost) -> bool:
	if post == null or String(post.id).strip_edges().is_empty():
		return false
	if _posts_by_id.has(post.id):
		return false
	_posts_by_id[post.id] = post
	_posts.append(post)
	return true


func has_post(post_id: StringName) -> bool:
	return _posts_by_id.has(post_id)


func get_post(post_id: StringName) -> FeedPost:
	return _posts_by_id.get(post_id, null)


func get_post_count() -> int:
	return _posts.size()


func get_posts_newest_first() -> Array[FeedPost]:
	var newest_first: Array[FeedPost] = []
	for index: int in range(_posts.size() - 1, -1, -1):
		newest_first.append(_posts[index])
	return newest_first


func build_post_options(saved_ids: Array[StringName] = []) -> Array[PostOption]:
	var options: Array[PostOption] = []
	for post: FeedPost in get_posts_newest_first():
		options.append(post.to_post_option(saved_ids.has(post.id)))
	return options


func clear() -> void:
	_posts.clear()
	_posts_by_id.clear()
