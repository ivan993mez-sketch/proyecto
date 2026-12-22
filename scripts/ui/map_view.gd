class_name MapView
extends Control

# Fog-of-war world map renderer showing discovered biomes, roads, landmarks,
# player position, death marker, and placed campfires.

var world: Node = null

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#0d1218"))
	if world == null or world.gen == null:
		return
	var g: WorldGenerator = world.gen
	var map_sz: float = minf(size.x, size.y) - 8.0
	var ox: float = (size.x - map_sz) * 0.5
	var oy: float = (size.y - map_sz) * 0.5
	var cell: float = map_sz / float(g.w)

	for y in range(g.h):
		for x in range(g.w):
			if not g.is_explored(x, y):
				continue
			var t: int = g.get_tile(x, y)
			var col := Color("#477542")
			match t:
				GameConstants.Tile.WATER, GameConstants.Tile.DEEP_WATER: col = Color("#266080")
				GameConstants.Tile.GRASS: col = Color("#467542")
				GameConstants.Tile.MEADOW_GRASS: col = Color("#6f9946")
				GameConstants.Tile.DIRT_ROAD, GameConstants.Tile.WOOD_BRIDGE: col = Color("#997752")
				GameConstants.Tile.SWAMP_MUD: col = Color("#46543a")
				GameConstants.Tile.MOUNTAIN_ROCK: col = Color("#737882")
				GameConstants.Tile.SNOW: col = Color("#dce8f2")
				GameConstants.Tile.WASTELAND_DIRT: col = Color("#735b4e")
				GameConstants.Tile.RUIN_FLOOR: col = Color("#8998a3")
				GameConstants.Tile.SAND: col = Color("#c9b37c")
				GameConstants.Tile.DUNGEON_FLOOR: col = Color("#3b4454")
				GameConstants.Tile.DUNGEON_WALL: col = Color("#1d232c")
			draw_rect(Rect2(ox + float(x) * cell, oy + float(y) * cell, cell + 0.5, cell + 0.5), col)

	# Landmarks (visible even through fog as faint beacons so players have goals!)
	for lm in g.landmarks:
		var lx: float = ox + float(lm["tx"]) * cell
		var ly: float = oy + float(lm["ty"]) * cell
		draw_circle(Vector2(lx, ly), 3.6, Color(0, 0, 0, 0.7))
		draw_circle(Vector2(lx, ly), 2.6, lm["color"])

	# Placed campfires
	if GameState.in_dungeon_id == "":
		for b in GameState.placed_buildings:
			if str(b.get("id", "")) == "campfire":
				var bx: float = ox + float(b["tx"]) * cell
				var by: float = oy + float(b["ty"]) * cell
				draw_circle(Vector2(bx, by), 2.2, Color("#ff8f2e"))

	# Death marker
	if GameState.has_death_marker and GameState.in_dungeon_id == "":
		var dtx: float = GameState.death_marker_pos.x / float(GameConstants.TILE_SIZE)
		var dty: float = GameState.death_marker_pos.y / float(GameConstants.TILE_SIZE)
		var dp := Vector2(ox + dtx * cell, oy + dty * cell)
		draw_line(dp + Vector2(-3, -3), dp + Vector2(3, 3), Color("#ff4757"), 2.0)
		draw_line(dp + Vector2(3, -3), dp + Vector2(-3, 3), Color("#ff4757"), 2.0)

	# Player position dot
	var ptx: float = world.player.global_position.x / float(GameConstants.TILE_SIZE)
	var pty: float = world.player.global_position.y / float(GameConstants.TILE_SIZE)
	var pp := Vector2(ox + ptx * cell, oy + pty * cell)
	draw_circle(pp, 4.2, Color(0, 0, 0, 0.85))
	draw_circle(pp, 3.0, Color("#ffffff"))
	draw_rect(Rect2(ox, oy, map_sz, map_sz), Color("#5c7382"), false, 1.5)
