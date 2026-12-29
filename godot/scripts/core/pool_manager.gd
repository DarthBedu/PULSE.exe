extends Node

## Global PoolManager & BattleAssetBank autoload.
## Caches shared 3D primitive meshes, materials, and reusable node pools
## so combat never allocates/compiles meshes or nodes mid-fight.

var _meshes: Dictionary = {}
var _materials: Dictionary = {}
var _pools: Dictionary = {}


func get_shared_mesh(key: StringName, factory: Callable) -> Mesh:
	if _meshes.has(key):
		var m = _meshes[key]
		if is_instance_valid(m):
			return m
	var created: Mesh = factory.call()
	_meshes[key] = created
	return created


func get_shared_material(key: StringName, factory: Callable) -> Material:
	if _materials.has(key):
		var mat = _materials[key]
		if is_instance_valid(mat):
			return mat
	var created: Material = factory.call()
	_materials[key] = created
	return created


func acquire_node(pool_key: StringName, factory: Callable, parent: Node = null) -> Node:
	var arr: Array = _pools.get(pool_key, [])
	while not arr.is_empty():
		var n = arr.pop_back()
		if is_instance_valid(n):
			if n.get_parent() != null:
				n.get_parent().remove_child(n)
			if parent != null:
				parent.add_child(n)
			if n is Node3D:
				n.visible = true
			return n
	var fresh: Node = factory.call()
	if parent != null:
		parent.add_child(fresh)
	return fresh


func release_node(pool_key: StringName, node: Node, max_pool_size: int = 24) -> void:
	if not is_instance_valid(node):
		return
	if node.has_meta("active_tweens"):
		var tweens = node.get_meta("active_tweens")
		if tweens is Array:
			for tw in tweens:
				if tw is Tween and tw.is_valid():
					tw.kill()
		node.remove_meta("active_tweens")
	if node.get_parent() != null:
		node.get_parent().remove_child(node)
	if node is Node3D:
		node.visible = false
	var arr: Array = _pools.get(pool_key, [])
	if arr.size() >= max_pool_size:
		node.queue_free()
		return
	arr.append(node)
	_pools[pool_key] = arr


func clear_pool(pool_key: StringName) -> void:
	if not _pools.has(pool_key):
		return
	for n in _pools[pool_key]:
		if is_instance_valid(n):
			n.queue_free()
	_pools.erase(pool_key)


func clear_all_pools() -> void:
	for k in _pools.keys():
		for n in _pools[k]:
			if is_instance_valid(n):
				n.queue_free()
	_pools.clear()


func _exit_tree() -> void:
	for k in _pools.keys():
		for n in _pools[k]:
			if is_instance_valid(n):
				n.free()
	_pools.clear()
	_meshes.clear()
	_materials.clear()
	AgentRoster.clear_caches()
	BnAtlas.clear_caches()
	NetDecalBuilder.clear_caches()
	NetMeshBuilder.clear_caches()
	BattleVoice.clear_caches()
