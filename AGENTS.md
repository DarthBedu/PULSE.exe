# Agent Guidelines: PULSE Project

## Critical Directive: Engine & Stack Mandate
- **WE ARE USING GODOT AND NO MORE KOTLIN.**
- The Godot 4 engine project located in `godot/` is the active and sole application/game frontend.
- **Do not write Kotlin.** The Android Kotlin implementation in `android/` is retired and deprecated.
- All game mechanics, cyber-PET features, tactile combat (Tensor Grid), dialogue, and mobile UI must be developed in Godot using GDScript.
- Packaging for Android is executed through Godot's export pipeline (`pulse_tensorgrid.apk`), not Gradle/Kotlin.
- When continuing or starting any task, consult `office/PLAN-GODOT.md` and `godot/`.
