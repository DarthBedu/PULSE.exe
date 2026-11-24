# Character creation (reusable)

Scene: `res://scenes/character/character_creation.tscn`
Script: `res://scripts/character/character_creation.gd` (class `CharacterCreation`)

Options come from `res://assets/sprites/creator/parts.json` through `AgentLookCompositor`, so any look made here works on Main, Talk and Agent.

## Use it from any scene

```gdscript
const CHARACTER_CREATION := preload("res://scenes/character/character_creation.tscn")

var creator: CharacterCreation = CHARACTER_CREATION.instantiate()
add_child(creator)
creator.appearance_confirmed.connect(_on_look_confirmed)
creator.canceled.connect(_on_look_cancelled)
creator.open_creator(false, Global.hero_look)   # false = normal mode, true = onboarding

func _on_look_confirmed(look: Dictionary) -> void:
	Global.hero_look = look
	SaveManager.save_game()   # the host decides what to save
```

- `open_creator(onboarding_mode, start_look)`: `start_look` is any saved look (old saves are converted). An empty dictionary starts from the default look.
- `appearance_confirmed(look)`: the normalized look (`body`, `face`, `hair`, `outfit`, `skin`, `hairColor`, `eyes`, `outfitColor`, `persona`).
- `canceled`: the Close button was pressed (not shown in onboarding mode).
- The scene saves nothing itself.

## Currently used by

- `scenes/main/main.tscn` as `AgentCreatorOverlay` (the host is `scripts/core/main_controller.gd`).

## Adding options

Add a PNG to `assets/sprites/creator/` and one entry to `parts.json`. No code change is needed.
