extends Node
## The one clock of the game. When the headset shows its own menu, or you take it off, everything stands still, and
## goes on from the same moment when you are back. Wait with these two, never with the tree's own timer or frames:
## those go on while the game stands still.

signal frame

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	get_tree().process_frame.connect(func(): if not get_tree().paused: frame.emit())

func wait(sec: float) -> Signal: return get_tree().create_timer(sec, false).timeout
