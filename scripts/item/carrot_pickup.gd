extends Area2D

# Mrkev (nos), ktera spadne snehulakovi pri utek. Kdyz na ni hrac stoupne, sebere ji
# a dostane boost: 50% sance na dvojnasobek ryb a ryby stoji 1.5x vic.
# Textura se nastavi pres _setup() (mrkev se vyrizne primo ze spritu snehulaka).

const GROUND_Y = -10   # vyska mrkve nad zemi
@onready var dialogueBox = preload("res://scenes/dialogue/dialogue_box.tscn")
var sprite: Sprite2D
var picked = false

# Mrkev se sklada kodem: sprite + kruhova kolize na sebrani
func _init() -> void:
	sprite = Sprite2D.new()
	sprite.scale = Vector2(2.5, 2.5)
	sprite.position = Vector2(0, GROUND_Y)
	add_child(sprite)
	var shape = CollisionShape2D.new()
	var circle = CircleShape2D.new()
	circle.radius = 30
	shape.shape = circle
	shape.position = Vector2(0, -5)
	add_child(shape)
	body_entered.connect(_on_body_entered)

# Nastavi obrazek mrkve
func _setup(tex: Texture2D) -> void:
	sprite.texture = tex

# Pad z obliceje snehulaka na zem (from = odkud pada, relativne k pozici na zemi)
func _fall(from: Vector2) -> void:
	monitoring = false
	sprite.position += from
	sprite.rotation = -0.4
	var tw = create_tween().set_parallel()
	tw.tween_property(sprite, "position", Vector2(0, GROUND_Y), 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_property(sprite, "rotation", 0.5, 0.7)
	tw.chain().tween_callback(func(): monitoring = true)

# Hrac na mrkev stoupl: sebere ji, dostane boost a ukaze se dialog
func _on_body_entered(body: Node2D) -> void:
	if picked or !body.is_in_group("player"):
		return
	picked = true
	Quests._setQuest(Quests.CARROT_PICKED)
	Inventory._giveCarrot()   # mrkev se ukaze v inventari jako specialni item
	var cam = body.get_node_or_null("Camera2D")
	if cam and "canWalk" in body:
		var dia = dialogueBox.instantiate()
		dia.dialogue.assign(["player: The snowman's carrot nose! It feels lucky...", "player: Carrot boost: 50% chance to catch double fish and fish sell for 1.5x more!"])
		cam.add_child(dia)
		body.canWalk = false
	queue_free()
