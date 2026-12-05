class_name RoleRules

# Pure match role rules with no node, UI, or network dependencies.
# Guarantee: every valid 4-to-6-player match assigns exactly 1 Peddler and N - 1 Citizens.

enum Role {
	NONE,
	CITIZEN,
	PEDDLER,
}


static func is_valid_assigned_role(role: int) -> bool:
	return role == Role.CITIZEN or role == Role.PEDDLER


static func get_role_name(role: Role) -> String:
	match role:
		Role.CITIZEN:
			return "Citizen"
		Role.PEDDLER:
			return "Peddler"
		_:
			return ""


static func assign_roles(
	player_ids: Array[String],
	rng: RandomNumberGenerator = null
) -> Dictionary[String, Role]:
	var roles: Dictionary[String, Role] = {}
	var count := player_ids.size()
	if count < LobbyState.DEFAULT_MIN_PLAYERS or count > LobbyState.DEFAULT_MAX_PLAYERS:
		return roles

	for player_id: String in player_ids:
		if player_id.is_empty() or player_id != player_id.strip_edges() or roles.has(player_id):
			return {}
		roles[player_id] = Role.CITIZEN

	var generator := rng
	if generator == null:
		generator = RandomNumberGenerator.new()
		generator.randomize()

	var peddler_index := generator.randi_range(0, count - 1)
	roles[player_ids[peddler_index]] = Role.PEDDLER
	return roles
