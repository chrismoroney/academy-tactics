class_name BattleGrid
extends RefCounted
## The map: terrain, distances and where a unit can walk.

const DIRECTIONS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

var width: int
var height: int
var _tiles: Array[Terrain] = []


static func from_rows(rows: Array[String], by_symbol: Dictionary[String, Terrain]) -> BattleGrid:
	var grid: BattleGrid = BattleGrid.new()
	grid.height = rows.size()
	grid.width = rows[0].length()
	for row: String in rows:
		assert(row.length() == grid.width, "Every map row must be the same length")
		for symbol: String in row:
			grid._tiles.append(by_symbol[symbol])
	return grid


static func distance(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)


func contains(tile: Vector2i) -> bool:
	return tile.x >= 0 and tile.y >= 0 and tile.x < width and tile.y < height


func terrain_at(tile: Vector2i) -> Terrain:
	return _tiles[tile.y * width + tile.x]


## Every tile within the movement allowance, with the cheapest cost to get there.
## Tiles in `blocked` cannot be entered. The start tile is always included.
func reachable(start: Vector2i, allowance: int, blocked: Array[Vector2i]) -> Dictionary[Vector2i, int]:
	var costs: Dictionary[Vector2i, int] = {start: 0}
	var open: Array[Vector2i] = [start]
	while not open.is_empty():
		var current: Vector2i = open.pop_front()
		for direction: Vector2i in DIRECTIONS:
			var next: Vector2i = current + direction
			if not contains(next) or next in blocked or not terrain_at(next).passable:
				continue
			var cost: int = costs[current] + terrain_at(next).move_cost
			if cost <= allowance and (not costs.has(next) or cost < costs[next]):
				costs[next] = cost
				open.append(next)
	return costs


## The cheapest route to `goal`, using the costs from reachable(). Leaves out the start.
func path(costs: Dictionary[Vector2i, int], start: Vector2i, goal: Vector2i) -> Array[Vector2i]:
	var route: Array[Vector2i] = []
	var current: Vector2i = goal
	while current != start and costs.has(current):
		route.push_front(current)
		var before: int = costs[current] - terrain_at(current).move_cost
		for direction: Vector2i in DIRECTIONS:
			if costs.get(current + direction, -1) == before:
				current += direction
				break
	return route


func tiles_in_range(from: Vector2i, min_range: int, max_range: int) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for y: int in height:
		for x: int in width:
			var steps: int = distance(from, Vector2i(x, y))
			if steps >= min_range and steps <= max_range:
				found.append(Vector2i(x, y))
	return found
