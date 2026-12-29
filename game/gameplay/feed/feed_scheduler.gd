class_name FeedScheduler

## Host-only wave and stagger post scheduler.
## Pure logic with injected RandomNumberGenerator for deterministic GdUnit4 tests.

# Wave sizes (1-4) and cadence (14-21 s at 6 players) keep posts arriving in readable bursts.
const MIN_WAVE_POSTS := 1
const MAX_WAVE_POSTS := 4
const MIN_WAVE_GAP_SEC := 14.0
const MAX_WAVE_GAP_SEC := 21.0
# Short intra-wave stagger avoids dumping multiple posts onto the feed in one frame.
const MIN_STAGGER_SEC := 0.8
const MAX_STAGGER_SEC := 1.5

var _rng: RandomNumberGenerator
var _wave_gap_min_sec := MIN_WAVE_GAP_SEC
var _wave_gap_max_sec := MAX_WAVE_GAP_SEC
var _pool: Array[PostResource] = []
var _pending_wave: Array[PostResource] = []
var _started := false
var _running := false
var _elapsed_sec := 0.0
var _stagger_left_sec := 0.0
var _wave_left_sec := 0.0


func _init(
	p_posts: Array[PostResource] = [],
	p_rng: RandomNumberGenerator = null,
	p_wave_gap_min_sec: float = MIN_WAVE_GAP_SEC,
	p_wave_gap_max_sec: float = MAX_WAVE_GAP_SEC
) -> void:
	if p_rng != null:
		_rng = p_rng
	else:
		_rng = RandomNumberGenerator.new()
		_rng.randomize()

	_wave_gap_min_sec = maxf(p_wave_gap_min_sec, 0.0)
	_wave_gap_max_sec = maxf(p_wave_gap_max_sec, _wave_gap_min_sec)

	for post: PostResource in p_posts:
		if post != null and not String(post.id).strip_edges().is_empty():
			_pool.append(post)

	_shuffle_pool()


func start() -> Array[FeedPost]:
	if _started:
		return []

	_started = true
	_running = true

	var landed: Array[FeedPost] = []
	var first_post: FeedPost = _draw_wave()
	if first_post != null:
		landed.append(first_post)
	if not _pool.is_empty():
		_wave_left_sec = _next_wave_gap_sec()
	return landed


func resume_after_handover(elapsed_sec: float, paused: bool) -> void:
	if _started:
		return
	_started = true
	_running = not paused
	_elapsed_sec = maxf(elapsed_sec, 0.0)
	if not _pool.is_empty():
		_wave_left_sec = _next_wave_gap_sec()


func pause() -> void:
	_running = false


func resume() -> void:
	if _started:
		_running = true


func is_running() -> bool:
	return _running


func get_elapsed_sec() -> float:
	return _elapsed_sec


func get_remaining_pool_count() -> int:
	return _pool.size()


func tick(delta: float) -> Array[FeedPost]:
	if not _running or delta <= 0.0:
		return []

	_elapsed_sec += delta
	var landed: Array[FeedPost] = []

	if not _pending_wave.is_empty():
		_stagger_left_sec -= delta
		while not _pending_wave.is_empty() and _stagger_left_sec <= 0.0:
			var next_post: PostResource = _pending_wave.pop_front()
			var landed_post: FeedPost = land_post(next_post)
			if landed_post != null:
				landed.append(landed_post)
			if not _pending_wave.is_empty():
				_stagger_left_sec += _next_stagger_sec()
			else:
				_stagger_left_sec = 0.0

	if not _pool.is_empty():
		_wave_left_sec -= delta
		while not _pool.is_empty() and _wave_left_sec <= 0.0:
			var wave_first: FeedPost = _draw_wave()
			if wave_first != null:
				landed.append(wave_first)
			if not _pool.is_empty():
				_wave_left_sec += _next_wave_gap_sec()
			else:
				_wave_left_sec = 0.0

	return landed


func land_post(post: PostResource) -> FeedPost:
	return FeedPost.from_resource(post, _elapsed_sec)


func _shuffle_pool() -> void:
	for i: int in range(_pool.size() - 1, 0, -1):
		var swap_index: int = _rng.randi_range(0, i)
		var temp: PostResource = _pool[i]
		_pool[i] = _pool[swap_index]
		_pool[swap_index] = temp


func _draw_wave() -> FeedPost:
	if _pool.is_empty():
		return null

	var wave_size: int = mini(_rng.randi_range(MIN_WAVE_POSTS, MAX_WAVE_POSTS), _pool.size())
	var had_pending := not _pending_wave.is_empty()
	var first_post: PostResource = _pool.pop_back()
	for _i: int in range(1, wave_size):
		_pending_wave.append(_pool.pop_back())

	if not had_pending and not _pending_wave.is_empty():
		_stagger_left_sec = _next_stagger_sec()

	return land_post(first_post)


func _next_stagger_sec() -> float:
	return _rng.randf_range(MIN_STAGGER_SEC, MAX_STAGGER_SEC)


func _next_wave_gap_sec() -> float:
	return _rng.randf_range(_wave_gap_min_sec, _wave_gap_max_sec)
