extends GdUnitTestSuite

const FIXED_SEED := 42
const STEP_SEC := 0.05


func test_seeded_shuffle_is_deterministic_without_repeats_or_input_mutation() -> void:
	var input_posts := _make_pool(12)
	var original_ids := _collect_resource_ids(input_posts)

	var first := FeedScheduler.new(input_posts, _make_rng(FIXED_SEED))
	var second := FeedScheduler.new(input_posts, _make_rng(FIXED_SEED))

	var first_landed := _drain_all(first, 300.0)
	var second_landed := _drain_all(second, 300.0)

	assert_array(_collect_resource_ids(input_posts)).is_equal(original_ids)
	assert_int(first_landed.size()).is_equal(12)
	assert_array(_collect_feed_ids(first_landed)).is_equal(_collect_feed_ids(second_landed))

	var seen: Dictionary[StringName, bool] = {}
	for post: FeedPost in first_landed:
		assert_bool(seen.has(post.id)).is_false()
		seen[post.id] = true
	assert_int(seen.size()).is_equal(12)


func test_init_skips_null_and_empty_id_posts() -> void:
	var valid_a := _make_post(&"post_001")
	var valid_b := _make_post(&"post_002")
	var empty_id := _make_post(&"")
	var blank_id := _make_post(&"  ")
	var mixed: Array[PostResource] = [null, valid_a, empty_id, valid_b, blank_id]

	var scheduler := FeedScheduler.new(mixed, _make_rng(FIXED_SEED))
	var landed := _drain_all(scheduler, 60.0)

	assert_int(landed.size()).is_equal(2)
	assert_int(scheduler.get_remaining_pool_count()).is_equal(0)


func test_start_drops_first_wave_immediately_with_stagger_in_bounds() -> void:
	var verified_stagger_count := 0
	for rng_seed: int in range(1, 25):
		var scheduler := FeedScheduler.new(_make_pool(20), _make_rng(rng_seed))
		var initial := scheduler.start()

		assert_int(initial.size()).is_equal(1)
		assert_float(initial[0].landed_at_sec).is_equal_approx(0.0, 0.001)

		var wave_posts: Array[FeedPost] = []
		wave_posts.append(initial[0])
		# Collect only the first wave before the earliest possible second wave (14s).
		var elapsed := 0.0
		while elapsed < 10.0:
			wave_posts.append_array(scheduler.tick(STEP_SEC))
			elapsed += STEP_SEC

		(
			assert_int(wave_posts.size())
			. is_between(
				FeedScheduler.MIN_WAVE_POSTS,
				FeedScheduler.MAX_WAVE_POSTS,
			)
		)
		for index: int in range(1, wave_posts.size()):
			var gap: float = wave_posts[index].landed_at_sec - wave_posts[index - 1].landed_at_sec
			(
				assert_float(gap)
				. is_between(
					FeedScheduler.MIN_STAGGER_SEC - STEP_SEC,
					FeedScheduler.MAX_STAGGER_SEC + STEP_SEC,
				)
			)
			verified_stagger_count += 1

	assert_int(verified_stagger_count).is_greater(0)


func test_subsequent_waves_respect_default_and_custom_wave_gap_bounds() -> void:
	for rng_seed: int in range(1, 15):
		var default_scheduler := FeedScheduler.new(_make_pool(20), _make_rng(rng_seed))
		var default_gap := _measure_second_wave_start(default_scheduler, 30.0)
		(
			assert_float(default_gap)
			. is_between(
				FeedScheduler.MIN_WAVE_GAP_SEC - STEP_SEC,
				FeedScheduler.MAX_WAVE_GAP_SEC + STEP_SEC,
			)
		)

		var custom_scheduler := FeedScheduler.new(_make_pool(20), _make_rng(rng_seed), 6.0, 8.0)
		var custom_gap := _measure_second_wave_start(custom_scheduler, 15.0)
		assert_float(custom_gap).is_between(6.0 - STEP_SEC, 8.0 + STEP_SEC)


func test_pause_and_resume_freeze_stagger_and_wave_timers() -> void:
	# Find a seed whose first wave has at least 2 posts so stagger is active right after start().
	var multi_post_seed := _find_multi_post_first_wave_seed()
	var baseline := FeedScheduler.new(_make_pool(12), _make_rng(multi_post_seed))
	var paused := FeedScheduler.new(_make_pool(12), _make_rng(multi_post_seed))

	var baseline_posts: Array[FeedPost] = baseline.start()
	var paused_posts: Array[FeedPost] = paused.start()

	# Advance partially into the first stagger, then pause and send ticks that must be ignored.
	baseline_posts.append_array(baseline.tick(0.4))
	paused_posts.append_array(paused.tick(0.4))

	paused.pause()
	assert_bool(paused.is_running()).is_false()
	assert_int(paused.tick(5.0).size()).is_equal(0)
	assert_int(paused.tick(25.0).size()).is_equal(0)
	assert_float(paused.get_elapsed_sec()).is_equal_approx(0.4, 0.001)

	paused.resume()
	assert_bool(paused.is_running()).is_true()

	# Continue ticking both identically; every post ID and landing time must match.
	for _step: int in range(600):
		baseline_posts.append_array(baseline.tick(STEP_SEC))
		paused_posts.append_array(paused.tick(STEP_SEC))

	assert_array(_collect_feed_ids(paused_posts)).is_equal(_collect_feed_ids(baseline_posts))
	for index: int in range(baseline_posts.size()):
		(
			assert_float(paused_posts[index].landed_at_sec)
			. is_equal_approx(
				baseline_posts[index].landed_at_sec,
				0.001,
			)
		)


func test_empty_pool_stops_quietly_without_repeating() -> void:
	var empty_scheduler := FeedScheduler.new([], _make_rng(FIXED_SEED))
	assert_int(empty_scheduler.start().size()).is_equal(0)
	assert_int(empty_scheduler.tick(30.0).size()).is_equal(0)
	assert_int(empty_scheduler.get_remaining_pool_count()).is_equal(0)

	var small_scheduler := FeedScheduler.new(_make_pool(2), _make_rng(FIXED_SEED))
	var landed := _drain_all(small_scheduler, 60.0)
	assert_int(landed.size()).is_equal(2)
	assert_int(small_scheduler.get_remaining_pool_count()).is_equal(0)

	for _extra: int in range(5):
		assert_int(small_scheduler.tick(30.0).size()).is_equal(0)


func test_land_post_injects_directly_at_current_elapsed_sec() -> void:
	var scheduler := FeedScheduler.new([], _make_rng(FIXED_SEED))
	scheduler.start()
	scheduler.tick(7.25)

	var injected_res := _make_post(&"fake_001")
	injected_res.factuality = PostResource.Factuality.FALSE
	var injected := scheduler.land_post(injected_res)

	assert_object(injected).is_not_null()
	assert_str(String(injected.id)).is_equal("fake_001")
	assert_float(injected.landed_at_sec).is_equal_approx(7.25, 0.001)
	assert_bool("factuality" in injected).is_false()
	assert_object(scheduler.land_post(null)).is_null()
	assert_object(scheduler.land_post(_make_post(&""))).is_null()


func test_start_is_idempotent_and_resume_before_start_does_not_run() -> void:
	var scheduler := FeedScheduler.new(_make_pool(6), _make_rng(FIXED_SEED))

	assert_bool(scheduler.is_running()).is_false()
	scheduler.resume()
	assert_bool(scheduler.is_running()).is_false()
	assert_int(scheduler.tick(5.0).size()).is_equal(0)
	assert_float(scheduler.get_elapsed_sec()).is_equal_approx(0.0, 0.001)

	var first_start := scheduler.start()
	var remaining_after_start := scheduler.get_remaining_pool_count()
	var second_start := scheduler.start()

	assert_int(first_start.size()).is_equal(1)
	assert_int(second_start.size()).is_equal(0)
	assert_int(scheduler.get_remaining_pool_count()).is_equal(remaining_after_start)

	scheduler.pause()
	assert_int(scheduler.start().size()).is_equal(0)
	assert_bool(scheduler.is_running()).is_false()


func test_tick_zero_and_negative_delta_are_safe() -> void:
	var scheduler := FeedScheduler.new(_make_pool(6), _make_rng(FIXED_SEED))
	scheduler.start()

	assert_int(scheduler.tick(0.0).size()).is_equal(0)
	assert_int(scheduler.tick(-1.0).size()).is_equal(0)
	assert_float(scheduler.get_elapsed_sec()).is_equal_approx(0.0, 0.001)


func _measure_second_wave_start(scheduler: FeedScheduler, max_sec: float) -> float:
	var initial := scheduler.start()
	assert_int(initial.size()).is_equal(1)
	var pool_after_wave_one := scheduler.get_remaining_pool_count()
	var elapsed := 0.0
	while elapsed < max_sec:
		var landed := scheduler.tick(STEP_SEC)
		elapsed += STEP_SEC
		if scheduler.get_remaining_pool_count() < pool_after_wave_one:
			assert_int(landed.size()).is_greater(0)
			return landed[landed.size() - 1].landed_at_sec
	return -1.0


func _find_multi_post_first_wave_seed() -> int:
	for candidate: int in range(1, 100):
		var probe := FeedScheduler.new(_make_pool(10), _make_rng(candidate))
		probe.start()
		var drawn := 10 - probe.get_remaining_pool_count()
		if drawn >= 2:
			return candidate
	return FIXED_SEED


func _drain_all(scheduler: FeedScheduler, total_sec: float) -> Array[FeedPost]:
	var landed: Array[FeedPost] = scheduler.start()
	var elapsed := 0.0
	while elapsed < total_sec:
		landed.append_array(scheduler.tick(STEP_SEC))
		elapsed += STEP_SEC
	return landed


func _make_rng(rng_seed: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	return rng


func _make_pool(count: int) -> Array[PostResource]:
	var posts: Array[PostResource] = []
	for index: int in range(count):
		posts.append(_make_post(StringName("post_%03d" % (index + 1))))
	return posts


func _make_post(post_id: StringName) -> PostResource:
	var post := PostResource.new()
	post.id = post_id
	post.source = "Source %s" % String(post_id)
	post.text = "Body for %s" % String(post_id)
	post.posted_at = "1 hour ago"
	post.likes = 25
	post.factuality = PostResource.Factuality.TRUE
	return post


func _collect_resource_ids(posts: Array[PostResource]) -> Array[String]:
	var ids: Array[String] = []
	for post: PostResource in posts:
		ids.append(String(post.id))
	return ids


func _collect_feed_ids(posts: Array[FeedPost]) -> Array[String]:
	var ids: Array[String] = []
	for post: FeedPost in posts:
		ids.append(String(post.id))
	return ids
