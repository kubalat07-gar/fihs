extends Area2D

# Oblast interakce: kdyz je hrac uvnitr a zmackne E (intereact),
# zavola _do() na rodici (NPC, voda, item, transport...).

var is_intereactable := false
@onready var parent = get_parent()
var player

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	if is_intereactable and Input.is_action_just_pressed("intereact") and player.canWalk:
		parent._do()


# hrac vesel do oblasti -> jde interagovat
func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player = body
		is_intereactable = true


# hrac odesel z oblasti
func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		is_intereactable = false
