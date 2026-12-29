---
name: gdscript-modular-architecture
description: >-
  Use this skill whenever creating a new GDScript, editing an existing script,
  or refactoring/splitting large scripts in the PULSE Godot 4 project (`godot/scripts/`).
  Enforces single-responsibility modular architecture (no monolithic scripts),
  documents the two Godot 4.7 extraction patterns, and provides the complete
  script responsibility mapping in `references/script-map.md` so edits land in
  the exact owning module.
---

# PULSE Modular GDScript Architecture & Refactoring Guide

Never stack unrelated features into one monolithic script. Before creating or editing any script in `godot/scripts/`, check [references/script-map.md](./references/script-map.md) to locate the exact module that owns that responsibility.

## 1. Size & Responsibility Rules

- **One Responsibility Per Script**: Separate orchestration/controllers, pure data tables, 3D/UI builders, stateless services, VFX, tutorials/guides, debug panels, and one-time events into distinct files.
- **Line-Count Guardrails**:
  - Target **≤ 400 lines** for new scripts.
  - At **~500–600 lines**, extract a cohesive subsystem into a helper module instead of appending more methods.
  - Never add new standalone subsystems (e.g. a new tutorial, debug panel, VFX family, or agent kit) directly into existing large hosts (`arena_25d.gd`, `battle_hud.gd`, `main_controller.gd`, `net_zone_base.gd`, `global.gd`, `tensor_grid_hub.gd`, `agent_tab.gd`).
- **One-Time Events**: Put one-time tutorials, escorts, or cutscenes in dedicated `events/*.gd` scripts (e.g., `net/events/`, `battle/events/`) and instantiate them **only** while their completion flag is `false`.

## 2. Standard Extraction Patterns

Choose one of these two `RefCounted` patterns (no extra scene-tree node overhead, full `class_name` autocomplete):

### Pattern A: Stateless Static Service / Builder
Use for pure helpers, mesh/material/theme builders, telemetry, and data operations.

```gdscript
extends RefCounted
class_name MyFeatureBuilder

static func build_something(host: Node3D, config: Dictionary) -> void:
	# Operate on host explicitly; keep state on host or return created objects.
	pass
```

Examples in this repo: `NetMeshBuilder`, `NetChatterBus`, `NetAbyssBuilder`, `PetOrganizerService`, `TelemetryIntelService`, `ShellThemeStylist`.

### Pattern B: Lazy-Bound Host Helper
Use for stateful subsystems (directors, debug controllers, VFX spawners, agent kits).

```gdscript
extends RefCounted
class_name MySubsystemHelper

var _host: Control = null

func _init(host: Control = null) -> void:
	_host = host
```

On the host script, instantiate lazily and keep thin 1-line delegators if external callers still invoke the method on the host:

```gdscript
var _my_helper: MySubsystemHelper = null

func _ensure_my_helper() -> MySubsystemHelper:
	if _my_helper == null:
		_my_helper = MySubsystemHelper.new(self)
	return _my_helper
```

Examples in this repo: `Ch1SpotlightGuide`, `HudTutorialDirector`, `HudDebugController`, `ArenaIntroDirector`, `ArenaBackdropBuilder`, `ArenaAgentKits`, `ArenaVfxSpawner`.

## 3. Godot 4.7 Strict GDScript Pitfalls (Mandatory Checklist)

When creating or extracting `RefCounted` helpers in Godot 4.7+:

1. **No `:=` on untyped `Variant` expressions**: Reading a dynamic property or calling a method on `_host` typed as `Node` / `Control` / `Node3D` returns `Variant`. Always write an explicit type:
   - Good: `var gen: int = _arena._battle_gen`
   - Bad: `var gen := _arena._battle_gen` (Parse Error in Godot 4.7)
2. **Never pass `self` (`RefCounted`) where a `Node` is expected**: Use `_host.get_tree()`, `_host.create_tween()`, `_host.add_child(...)`, `BattleVoice.play(_arena, ...)`.
3. **Prefix every host member**: Check all moved code for bare references to host `@onready` vars, state vars, constants, signals, and `Node` methods (`get_node_or_null`, `global_position`, `visible`, `get_process_delta_time`).
4. **Match delegator signatures 1:1**: If the host keeps a forwarding wrapper, its parameter count, order, types, and defaults must exactly match both the helper and all callers.

## 4. Workflow for Adding or Refactoring Scripts

1. **Lookup First**: Read [references/script-map.md](./references/script-map.md) to find the owning script or the right folder for a new module.
2. **Design Before Writing**: If adding a feature touches >150 lines, create a dedicated helper/service script upfront instead of growing an existing host.
3. **Update the Map**: Whenever you add, rename, split, or remove a script, update [references/script-map.md](./references/script-map.md) in the same task.
4. **Verify Headless**: Run the bounded Godot verification runner and confirm `GODOT_VERIFY_PASS` (**0** `SCRIPT ERROR` / `Parse Error` lines):
   ```powershell
   powershell -ExecutionPolicy Bypass -File "c:\Work\pulse\godot\tools\verify_godot.ps1" -Mode check
   ```
   *(Use `-Mode script -Script "res://scripts/..."` for fast single-file checks, and `-Mode import` only when adding/changing PNG/WAV/binary assets.)*
