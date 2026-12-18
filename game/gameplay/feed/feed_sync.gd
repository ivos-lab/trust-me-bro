class_name FeedSync
extends Node

## Syncs landed feed posts from the host to every phone in the match.
##
## Mounted at /root/Main/Match/FeedSync on every phone so RPC paths match.
## Host-only _scheduler reads PostResource items (with factuality) and turns
## them into public FeedPost objects. Factuality never enters _state or RPCs.

signal post_landed(post: FeedPost)
signal feed_reset

var _state := FeedState.new()
var _scheduler: FeedScheduler = null
var _peer_ids_provider := Callable()


func _process(delta: float) -> void:
	if _scheduler == null or not _scheduler.is_running():
		return
	if not _is_host_authority():
		return
	var landed := _scheduler.tick(delta)
	for post: FeedPost in landed:
		_apply_and_broadcast_post(post)


## Host only. Resets local feed state and prepares the shuffled situation pool.
func setup_host(posts: Array[PostResource], peer_ids_provider: Callable = Callable()) -> void:
	_state.clear()
	_scheduler = FeedScheduler.new(posts)
	_peer_ids_provider = peer_ids_provider
	feed_reset.emit()


## Host only. Drops the first wave immediately and begins scheduling later waves.
func start_feed() -> void:
	if _scheduler == null or not _is_host_authority():
		return
	var landed := _scheduler.start()
	for post: FeedPost in landed:
		_apply_and_broadcast_post(post)


func pause_feed() -> void:
	if _scheduler != null:
		_scheduler.pause()


func resume_feed() -> void:
	if _scheduler != null:
		_scheduler.resume()


## Single host choke-point to land a post (also used by Peddler fakes in IV-98).
func land_post(post: PostResource) -> FeedPost:
	if _scheduler == null or not _is_host_authority():
		return null
	var landed := _scheduler.land_post(post)
	if landed == null:
		return null
	if not _apply_and_broadcast_post(landed):
		return null
	return landed


func get_posts_newest_first() -> Array[FeedPost]:
	return _state.get_posts_newest_first()


func build_post_options(saved_ids: Array[StringName] = []) -> Array[PostOption]:
	return _state.build_post_options(saved_ids)


@rpc("authority", "call_remote", "reliable")
func notify_post_landed(post_dict: Dictionary) -> void:
	var post := FeedPost.from_dict(post_dict)
	if post == null:
		return
	if _state.add_post(post):
		post_landed.emit(post)


func _apply_and_broadcast_post(post: FeedPost) -> bool:
	if not _state.add_post(post):
		return false
	post_landed.emit(post)
	_broadcast_post(post)
	return true


func _broadcast_post(post: FeedPost) -> void:
	if not is_inside_tree():
		return
	if not multiplayer.has_multiplayer_peer() or not multiplayer.is_server():
		return
	var peer_ids := _get_admitted_peer_ids()
	if peer_ids.is_empty():
		return
	var payload := post.to_dict()
	for peer_id: int in peer_ids:
		if peer_id > 1:
			notify_post_landed.rpc_id(peer_id, payload)


func _get_admitted_peer_ids() -> Array[int]:
	if _peer_ids_provider.is_valid():
		var raw_ids: Variant = _peer_ids_provider.call()
		var peer_ids: Array[int] = []
		if raw_ids is Array:
			for value: Variant in raw_ids:
				if value is int:
					peer_ids.append(value)
		return peer_ids
	return NetworkManager.get_admitted_peer_ids()


func _is_host_authority() -> bool:
	if not _peer_ids_provider.is_valid() and not NetworkManager.is_host():
		return false
	if is_inside_tree() and multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
		return false
	return true
