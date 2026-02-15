extends Node
## Global event bus (autoload "EventBus"). Systems talk through these signals instead of
## holding references to each other. Keep this list short.

## A story flag or counter changed (see the "Story" autoload).
signal flag_changed(flag: StringName, value: Variant)
## Generic named event, e.g. "zone_enter:bathroom" or "beat:intercom".
signal event(id: StringName, data: Dictionary)
## The player used an interactable.
signal interacted(interactable: Node, actor: Node)
## A task (chore) was completed.
signal task_completed(task_id: StringName)
## The list of open objectives changed.
signal objectives_changed
## Show a line of text: speaker key may be empty (inner thought), text is a translation key.
signal line_requested(line: Resource)
## A queued line has just appeared on screen and stays for `duration` seconds (voices, mouth movement).
signal line_started(line: Resource, duration: float)
## A JHChoice to show once the current lines have played.
signal choice_requested(choice: Resource)
## The player picked option `index` of a JHChoice.
signal choice_made(choice: Resource, index: int)
## Ask the UI to show a short inner thought by translation key.
signal thought_requested(text_key: StringName, duration: float)
## Ask the UI to show a small English translation for a Japanese text key.
signal translation_requested(ja_key: StringName)
## Full-screen fade. alpha 0 = clear, 1 = black.
signal fade_requested(alpha: float, seconds: float)
## What the crosshair is pointing at: prompt text ("" = nothing), hold progress 0..1 (-1 = no hold).
signal prompt_changed(text: String, progress: float)
## Player gameplay state.
signal player_controls_changed(enabled: bool)
## Save / load finished.
signal state_loaded
