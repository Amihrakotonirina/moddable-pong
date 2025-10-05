@tool
class_name HUD
extends CanvasLayer

## The color of the scores and middle line.
@export var color: Color = Color.WHITE:
	set = _set_color

## The size of the score numbers.
@export_range(50, 500, 1) var font_size: float = 200.0:
	set = _set_font_size

## Select a system font to replace the default one.
@export var font: SystemFont:
	set = _set_font

@onready var _score_labels = {
	Global.Player.LEFT: %PlayerLeftScore,
	Global.Player.RIGHT: %PlayerRightScore,
}


# Called when the node enters the scene tree for the first time.
func _ready():
	if Engine.is_editor_hint():
		return

	Global.hud_added.emit()
	Global.score_changed.connect(_on_score_changed)


func _on_score_changed():
	set_players_scores(Global.score[Global.Player.LEFT], Global.score[Global.Player.RIGHT])


func _set_font_size(new_font_size: float):
	font_size = new_font_size
	if not is_node_ready():
		await ready
	for label: Label in _score_labels.values():
		label.add_theme_font_size_override("font_size", roundi(font_size))
		# Adjust the pivot to the new size:
		label.pivot_offset = Vector2(240.0, 176.0 * font_size / 200.0)


func _set_font(new_font: SystemFont):
	font = new_font
	if not is_node_ready():
		await ready
	for label: Label in _score_labels.values():
		label.add_theme_font_override("font", font)


func _set_color(new_color: Color):
	if not is_node_ready():
		await ready
	color = new_color
	%Lines.modulate = color
	for label in _score_labels.values():
		label.add_theme_color_override("font_color", color)


## Sets the score for each player:
func set_players_scores(left_score: int, right_score: int):
	var left_text = _score_labels[Global.Player.LEFT].text
	if str(left_score) != left_text:
		_score_labels[Global.Player.LEFT].text = str(left_score)
		DampedOscillator.animate(
			_score_labels[Global.Player.LEFT], "rotation", 300.0, 7.0, -95.0, 0.5
		)
	var right_text = _score_labels[Global.Player.RIGHT].text
	if str(right_score) != right_text:
		_score_labels[Global.Player.RIGHT].text = str(right_score)
		DampedOscillator.animate(
			_score_labels[Global.Player.RIGHT], "rotation", 300.0, 7.0, 95.0, 0.5
		)


## Display a victory message and Replay / Exit Buttons
func show_game_over(message: String):
	print("game over")
	var panel = %GameOverPanel
	var label = panel.find_child("GameOverLabel")
	label.text = message
	panel.show()
	
	# Stop the game : deactivates ball and paddles
	for ball in get_tree().get_nodes_in_group("balls"):
		ball.linear_velocity = Vector2.ZERO
		ball.set_physics_process(false)
	for paddle in get_tree().get_nodes_in_group("paddles"):
		paddle.set_process(false)

	# Connect buttons if not yet connected
	var replay_btn = panel.get_node("ReplayButton")
	var quit_btn = panel.get_node("QuitButton")
	if not replay_btn.is_connected("pressed", Callable(self, "_on_replay_pressed")):
		replay_btn.connect("pressed", Callable(self, "_on_replay_pressed"))

	if not quit_btn.is_connected("pressed", Callable(self, "_on_quit_pressed")):
		quit_btn.connect("pressed", Callable(self, "_on_quit_pressed"))



func _on_replay_pressed():
	print('replay')
	# Hide the panel
	%GameOverPanel.hide()
	
	# Reset the score
	Global.score[Global.Player.LEFT] = 0
	Global.score[Global.Player.RIGHT] = 0
	Global.score_changed.emit()
	
	# Reset ball and paddles
	for ball in get_tree().get_nodes_in_group("balls"):
		ball.queue_free()  # delete existing ball
	for spawner in get_tree().get_nodes_in_group("ball spawners"):
		spawner.spawn()   # rebuild the ball

func _on_quit_pressed():
	get_tree().quit()
	
