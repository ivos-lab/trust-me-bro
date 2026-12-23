# Feed

This folder owns the shared match feed: scheduling post drops on the host, syncing landed posts to every phone, storing landed posts, and displaying them in the handheld phone overlay.

## Files

- `feed_post.gd` (`FeedPost`): Public landed post data (`id`, `source`, `text`, `posted_at`, `likes`, `shares`, `comments`, `landed_at_sec`). Reuses `CommentResource` entries and builds `PostOption` items for workstations.
- `feed_state.gd` (`FeedState`): Public list of landed posts for one match, ordered newest first, with duplicate protection.
- `feed_scheduler.gd` (`FeedScheduler`): Host-only wave and stagger scheduler. Pure logic with an injectable `RandomNumberGenerator` for deterministic tests.
- `feed_sync.gd` (`FeedSync`): Match child node at `/root/Main/Match/FeedSync`. Ticks `FeedScheduler` on the host and sends `notify_post_landed` over reliable RPC to admitted client peers.
- `feed.tscn` / `feed.gd` (`Feed`): Bottom-right mini-phone toggle button with unread badge and center-bottom handheld phone overlay (`%PhonePanel`, tap-outside `%DimBackdrop`, `"New posts ↑"` scroll pill, and editor-authored `AnimationPlayer` clips `open_phone`, `close_phone`, and `notify`) mounted under `Match/HUD`.
- `feed_post_card.tscn` / `feed_post_card.gd` (`FeedPostCard`): Single social-media post card showing avatar initial, `source`, fictional `posted_at`, `text`, `likes`, `shares`, collapsed-by-default `"Comments (N)"` toggle, hidden `%ActionRow` container, and editor-authored `landed` highlight animation.
- `feed_comment_item.tscn` / `feed_comment_item.gd` (`FeedCommentItem`): Single comment bubble lazy-instantiated inside `%CommentsSection` when a player expands comments on a card.

## Public vs Host-Only Separation

`PostResource.factuality` stays on the host phone at all times:

- **Host only**: `SituationLoader` loads the situation resource and `FeedScheduler` holds the shuffled `Array[PostResource]` pool.
- **Every phone**: `FeedPost`, `FeedState`, `notify_post_landed` RPC dictionaries, `Feed`, `FeedPostCard`, and `FeedCommentItem` contain only public post fields. `FeedPost.from_dict()` drops unknown keys (including `"factuality"` and `"segment"`).

## Hook Points for Upcoming Features

- **MatchTimer (`IV-78`)**: Wired in `game/gameplay/match/match.gd`. `Match.set_match_time(seconds, paused)` calls `_feed_sync.pause_feed()` when paused and `_feed_sync.resume_feed()` when running, while keeping `FeedSync` decoupled from `MatchSync`.
- **Workstations**: Call `_feed_sync.build_post_options(saved_ids)` and pass the returned `Array[PostOption]` into `Workstation.set_post_options(...)`.
- **Saved Posts (`IV-85`)**: Pass the local player's saved `Array[StringName]` into `_feed_sync.build_post_options(saved_ids)` so each `PostOption` marks `is_saved` in newest-first order (allowing `Workstation` to sort saved posts first), and add Save controls inside `FeedPostCard`'s hidden `%ActionRow`.
- **Player Scaling (`IV-84`)**: Pass scaled wave gap bounds to `FeedScheduler.new(posts, rng, wave_gap_min_sec, wave_gap_max_sec)` when configuring the host scheduler.
- **Peddler Fakes (`IV-98`)**: On the host, pass the fake `PostResource` into `_feed_sync.land_post(post)` so it goes through the same state, signal, and RPC path as scheduled posts.
