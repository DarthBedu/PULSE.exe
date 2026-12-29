extends RefCounted
class_name NetPathfinder

## Reusable A* grid pathfinder for Net overworld zones using Godot's AStarGrid2D.
## Supports obstacle inflation, nearest-walkable snapping (so clicking buildings
## or routing to NPCs resolves cleanly), and line-of-sight string-pull smoothing.

const CELL_SIZE: float = 0.50
const NAV_PAD: float = 0.22
const LOS_STEP: float = 0.25

var _astar: AStarGrid2D = AStarGrid2D.new()
var _dirty: bool = true
var _origin: Vector2 = Vector2.ZERO
var _grid_w: int = 0
var _grid_h: int = 0
var _last_bounds: Vector2 = Vector2.ZERO
var _circles: Array[Dictionary] = []
var _rects: Array[Rect2] = []

func mark_dirty() -> void:
	_dirty = true

func rebuild(bounds: Vector2, circle_obstacles: Array[Dictionary], rect_obstacles: Array[Rect2]) -> void:
	_last_bounds = bounds
	_circles = circle_obstacles
	_rects = rect_obstacles
	_origin = Vector2(-bounds.x, -bounds.y)
	_grid_w = maxi(2, int(ceil((bounds.x * 2.0) / CELL_SIZE)))
	_grid_h = maxi(2, int(ceil((bounds.y * 2.0) / CELL_SIZE)))

	_astar = AStarGrid2D.new()
	_astar.region = Rect2i(0, 0, _grid_w, _grid_h)
	_astar.cell_size = Vector2(CELL_SIZE, CELL_SIZE)
	_astar.offset = _origin + Vector2(CELL_SIZE * 0.5, CELL_SIZE * 0.5)
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_astar.update()

	for iy in range(_grid_h):
		var wz: float = _origin.y + (float(iy) + 0.5) * CELL_SIZE
		for ix in range(_grid_w):
			var wx: float = _origin.x + (float(ix) + 0.5) * CELL_SIZE
			if _is_point_blocked(Vector2(wx, wz), NAV_PAD):
				_astar.set_point_solid(Vector2i(ix, iy), true)
	_dirty = false

func _is_point_blocked(pt: Vector2, pad: float) -> bool:
	for obs in _circles:
		var center: Vector2 = obs["pos"] as Vector2
		var r: float = float(obs["radius"]) + pad
		if pt.distance_squared_to(center) < r * r:
			return true
	for rect in _rects:
		var inf := Rect2(rect.position.x - pad, rect.position.y - pad, rect.size.x + pad * 2.0, rect.size.y + pad * 2.0)
		if inf.has_point(pt):
			return true
	return false

func _world_to_cell(pt: Vector2) -> Vector2i:
	var ix: int = clampi(int(floor((pt.x - _origin.x) / CELL_SIZE)), 0, maxi(0, _grid_w - 1))
	var iy: int = clampi(int(floor((pt.y - _origin.y) / CELL_SIZE)), 0, maxi(0, _grid_h - 1))
	return Vector2i(ix, iy)

func _cell_to_world(cell: Vector2i) -> Vector2:
	return Vector2(_origin.x + (float(cell.x) + 0.5) * CELL_SIZE, _origin.y + (float(cell.y) + 0.5) * CELL_SIZE)

func _find_nearest_walkable(cell: Vector2i) -> Vector2i:
	if not _astar.is_point_solid(cell):
		return cell
	for rad in range(1, 11):
		var best: Vector2i = cell
		var best_d: int = 999999
		var found: bool = false
		for dy in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				if maxi(absi(dx), absi(dy)) != rad:
					continue
				var cx: int = cell.x + dx
				var cy: int = cell.y + dy
				if cx < 0 or cy < 0 or cx >= _grid_w or cy >= _grid_h:
					continue
				var cand := Vector2i(cx, cy)
				if not _astar.is_point_solid(cand):
					var d2: int = dx * dx + dy * dy
					if d2 < best_d:
						best_d = d2
						best = cand
						found = true
		if found:
			return best
	return cell

func _has_los(a: Vector2, b: Vector2) -> bool:
	var dist: float = a.distance_to(b)
	if dist <= LOS_STEP:
		return true
	var steps: int = maxi(2, int(ceil(dist / LOS_STEP)))
	for i in range(1, steps):
		var t: float = float(i) / float(steps)
		var sample: Vector2 = a.lerp(b, t)
		if _is_point_blocked(sample, NAV_PAD):
			return false
	return true

func _smooth_path(raw: PackedVector2Array) -> Array[Vector2]:
	var n: int = raw.size()
	var out: Array[Vector2] = []
	if n == 0:
		return out
	if n <= 2:
		for pt in raw:
			out.append(pt)
		return out
	var anchor: int = 0
	out.append(raw[0])
	while anchor < n - 1:
		var furthest: int = anchor + 1
		for cand in range(n - 1, anchor + 1, -1):
			if _has_los(raw[anchor], raw[cand]):
				furthest = cand
				break
		out.append(raw[furthest])
		anchor = furthest
	return out

func find_path(from_xz: Vector2, to_xz: Vector2, bounds: Vector2, circle_obstacles: Array[Dictionary], rect_obstacles: Array[Rect2]) -> Array[Vector2]:
	if _dirty or not bounds.is_equal_approx(_last_bounds):
		rebuild(bounds, circle_obstacles, rect_obstacles)
	else:
		_circles = circle_obstacles
		_rects = rect_obstacles
	var s_cell: Vector2i = _find_nearest_walkable(_world_to_cell(from_xz))
	var e_cell: Vector2i = _find_nearest_walkable(_world_to_cell(to_xz))
	var raw: PackedVector2Array = _astar.get_point_path(s_cell, e_cell)
	if raw.is_empty():
		return []
	var smooth: Array[Vector2] = _smooth_path(raw)
	if smooth.size() >= 1:
		smooth[0] = from_xz
	return smooth
