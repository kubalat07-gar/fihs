extends RigidBody2D

# Pohyblivy pruh v minihre: jede z nahodne strany listy ke stredu.
# speed zvysuje catch.gd po kazdem zaseknuti; caught = pruh byl zaseknuty.

var rd = RandomNumberGenerator.new()
var startdir
@export var speed = 10000
var caught = false
# prut uz nezpomaluje rychlost pruhu, jen zrychlovani (viz catch.gd)

func _ready() -> void:
	# schovat, dokud nevjede do pole (ukaze ho fisharea._on_bar_area_entered)
	visible = false
	_restart()

func _physics_process(delta: float) -> void:
	linear_velocity = Vector2(speed * delta * -startdir, 0)

# Pruh zacne nahodne vlevo nebo vpravo a jede ke stredu
func _restart() -> void:
	startdir = [-1, 1].pick_random()
	position.x = rd.randi_range(350, 450) * startdir
