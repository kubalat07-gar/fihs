extends StaticBody2D

# NPC (snehulak). Obycejny NPC rekne dialogue a pak afterDialogue.
# Se scarfQuest = quest snehulaka: sala -> klobouk -> sebere ti vybaveni a utece
# (kutali se po escapePath, kaci stromy a upusti mrkev).

# Dialogy: kazdy radek je "mluvci: text" (mluvci viz SPEAKERS v dialogue_box.gd),
# oblicej a hlas se k mluvcimu doplni samy.
@export var dialogue: Array[String]
@export var afterDialogue: Array[String]
@onready var dialogueBox = preload("res://scenes/dialogue/dialogue_box.tscn")
var dia
@onready var player = get_node("../Player")
@onready var cam = player.get_node("Camera2D")
@onready var sprite = get_node("Sprite2D")
var talked = false
@export var talkedQuest: int
@export var defaultSprite: String

# Pozadavek "true fisherman": NPC normalne promluvi jen kdyz mas nejlepsi
# prut/hook/bait z obchodu a aspon 1 rybu od kazdeho druhu v akvarku.
# Jinak rekne rejectDialogue (poprve) a pak uz jen rejectAgainDialogue.
@export var requireTrueFisherman = false
@export var rejectDialogue: Array[String] = ["player: Hello", "snowman: Hi", "player: Do you need any help?", "snowman: Yes, but not from someone who does not even have a full aquarium and the best gear."]
@export var rejectAgainDialogue: Array[String] = ["snowman: Leave me alone, I need a true fisherman to help."]
var rejected = false

# Quest se salou: kdyz splnis "true fisherman", snehulak te posle vylovit jeho salu.
# Dokud ji nemas, rika scarfWaitDialogue. Kdyz ji prineses, nasadi si ji (scarfSprite).
@export var scarfQuest = false
@export var scarfSprite: String = "res://assets/sprites/characters/npc/snowman/snowman1.png"
@export var scarfStartDialogue: Array[String] = ["snowman: Now that you are ready, I need you to fish out my scarf."]
@export var scarfWaitDialogue: Array[String] = ["snowman: My scarf is still somewhere in the water. Keep fishing!"]
# Po odevzdani saly ti hned da quest na klobouk (scarfDone + hatStart v jednom dialogu)
@export var scarfDoneDialogue: Array[String] = ["snowman: My scarf! Thank you, true fisherman!", "snowman: But my head is still cold... Could you fish out my hat too?"]

# Quest s kloboukem: kdyz ho prineses, nasadi si ho (hatSprite = sala + klobouk)
@export var hatSprite: String = "res://assets/sprites/characters/npc/snowman/snowman3.png"
@export var hatWaitDialogue: Array[String] = ["snowman: My hat is still somewhere in the water. Keep fishing!"]
@export var hatDoneDialogue: Array[String] = ["snowman: Thank you for my hat! Now I can finally leave this place...", "snowman: But first, I'm gonna take your gear! HAHAHAHAHA....."]
@export var hatAfterDialogue: Array[String] = ["snowman: Nice gear you had. HAHAHA....."]

# Called when the node enters the scene tree for the first time.
# Vzhled snehulaka podle stavu questu (po nacteni levelu / savu)
func _ready() -> void:
	sprite.texture = load(defaultSprite)
	if scarfQuest:
		if Quests._hasQuest(Quests.HAT_DONE):
			# snehulak uz utekl -> neni tu a stromy na ceste uz jsou pryc
			sprite.texture = load(hatSprite)   # kvuli stejne pozici nohou jako pri utek
			_clearWholePath()
			if !Quests._hasQuest(Quests.CARROT_PICKED):
				_spawnCarrot(position, false)   # mrkev porad lezi tam, kde spadla
			queue_free()
			return
		elif Quests._hasQuest(Quests.SCARF_DONE):
			sprite.texture = load(scarfSprite)


# ---------------------------------------------------------------------------
# Utek snehulaka po poslednim questu: spodni koule se kutali po escapePath
# a stromy, kolem kterych projede, zmizi (aby tam mohl i hrac).
# escapePath = body cesty (nohy snehulaka) relativne k jeho startovni pozici
@export var escapePath: PackedVector2Array = PackedVector2Array([Vector2(0, 0), Vector2(0, 80), Vector2(44, 183), Vector2(177, 228), Vector2(367, 278), Vector2(558, 354), Vector2(710, 430), Vector2(900, 445), Vector2(1050, 450)])
@export var escapeSpeed = 232
@export var treeLayer: NodePath = "../Props"
# Kolik stromu kolem nohou snehulaka zmizi (ve svete): do stran, nad a pod nim
@export var clearHalfWidth = 64.0
@export var clearAbove = 100.0
@export var clearBelow = 160.0
# Hotove casti snehulaka pro utek, vyrezane ze snowman3.png (= hatSprite).
# Kdyz se zmeni hatSprite, je potreba tyhle obrazky udelat znovu.
const TOP_TEX = preload("res://assets/sprites/characters/npc/snowman/snowman3_top.png")          # vsechno krome spodni koule
const TOP_NO_NOSE_TEX = preload("res://assets/sprites/characters/npc/snowman/snowman3_top_nonose.png")   # to same bez mrkve
const BALL_TEX = preload("res://assets/sprites/characters/npc/snowman/snowman3_ball.png")        # spodni koule (toci se)
const CARROT_TEX = preload("res://assets/sprites/characters/npc/snowman/carrot.png")
const BALL_CENTER = Vector2(30.5, 114.5) # stred spodni koule ve spritu (v pixelech)
const BALL_R = 29.5                      # polomer spodni koule
var escapeAfterDialogue = false
var escaping = false
var escapeStart: Vector2
var escapeIndex = 1
var ball: Sprite2D
var ballRadius = 30.0
# po konci escapePath se kutali dal, dokud neopusti obrazovku (pojistka: max vzdalenost)
@export var exitMaxDistance = 3000.0
var exitTravelled = 0.0

# Jak daleko za koncem escapePath zmizi stromy (i po nacteni levelu):
# az za posledni strom v treeLayer ve smeru utek (max exitMaxDistance)
func _exitClearDistance(from: Vector2, dir: Vector2) -> float:
	var trees = get_node_or_null(treeLayer) as TileMapLayer
	if trees == null:
		return 0.0
	var used = trees.get_used_rect()
	var s = trees.global_scale
	var tile = Vector2(trees.tile_set.tile_size) * s
	var area = Rect2(trees.to_global(trees.map_to_local(used.position)) - tile / 2.0, Vector2(used.size) * tile)
	area = area.grow_individual(clearHalfWidth, clearBelow, clearHalfWidth, clearAbove)
	var d = 0.0
	while d < exitMaxDistance and area.has_point(from + dir * d):
		d += 16.0
	return d

# Je jeste nejaka cast snehulaka (horni cast nebo koule) videt na obrazovce?
func _isOnScreen() -> bool:
	var vp = get_viewport()
	var screen = vp.get_canvas_transform().affine_inverse() * vp.get_visible_rect()
	var r = sprite.global_transform * sprite.get_rect()
	if ball:
		r = r.merge(ball.global_transform * ball.get_rect())
	return screen.intersects(r)

# Pohyb pri utek: jde bod po bodu po escapePath, pak dal mimo obrazovku
func _process(delta: float) -> void:
	if !escaping:
		return
	var step = escapeSpeed * delta
	if escapeIndex >= escapePath.size():
		_rollOffScreen(step)
		return
	var target = escapeStart + escapePath[escapeIndex]
	var dist = position.distance_to(target)
	var dir = (target - position).normalized()
	if dist <= step:
		position = target
		if escapeIndex == carrotDropIndex:
			_dropCarrot()
		escapeIndex += 1
	else:
		position += dir * step
	_roll(minf(step, dist), dir)

# Konec cesty -> kutali se dal stejnym smerem, dokud nezmizi z obrazovky
func _rollOffScreen(step: float) -> void:
	var exitDir = _exitDirection()
	position += exitDir * step
	exitTravelled += step
	_roll(step, exitDir)
	if !_isOnScreen() or exitTravelled > exitMaxDistance:
		escaping = false
		# zbytek cesty mimo obrazovku vycisti hned (stejne jako po nacteni levelu)
		var rest = _exitClearDistance(_feet(), exitDir)
		if rest > 0.0:
			_clearSegment(_feet(), _feet() + exitDir * rest)
		queue_free()

# Koule se otoci o ujetou vzdalenost (doprava po smeru hodinovych rucicek)
# a stromy kolem nohou zmizi
func _roll(moved: float, dir: Vector2) -> void:
	ball.rotation += moved / ballRadius * (1.0 if dir.x >= 0 else -1.0)
	_clearTreesAt(_feet())

# Smer, kterym se kutali po konci escapePath (smer posledniho useku cesty)
func _exitDirection() -> Vector2:
	var n = escapePath.size()
	return (escapePath[n - 1] - escapePath[n - 2]).normalized() if n >= 2 else Vector2.RIGHT

# V pulce cesty mu upadne mrkev (nos) - bod escapePath[carrotDropIndex]
@export var carrotDropIndex = 4
const NOSE_ROW = 41                    # radek spritu, kde je nos (odtud mrkev pada)
const CARROT_GROUND_OFFSET = Vector2(-40, 0)   # kam mrkev dopadne vedle nohou

# Polozi mrkev na zem. start = startovni pozice snehulaka (pred utekem).
func _spawnCarrot(start: Vector2, falling: bool) -> void:
	if !Quests._hasQuest(Quests.HAT_DONE) or Quests._hasQuest(Quests.CARROT_PICKED):
		return
	if carrotDropIndex >= escapePath.size():
		return
	var carrot = Area2D.new()
	carrot.set_script(load("res://scripts/item/carrot_pickup.gd"))
	carrot._setup(CARROT_TEX)
	var feetOffset = _feet() - global_position
	carrot.position = start + escapePath[carrotDropIndex] + feetOffset + CARROT_GROUND_OFFSET
	get_parent().add_child.call_deferred(carrot)
	if falling:
		# odkud pada = nos snehulaka
		var nose = sprite.position + Vector2(-8, NOSE_ROW - sprite.texture.get_height() / 2.0) * sprite.scale
		var from = (position + nose) - carrot.position
		carrot.ready.connect(func(): carrot._fall(from))

func _dropCarrot() -> void:
	sprite.texture = TOP_NO_NOSE_TEX   # misto nosu uz je jen hlava
	_spawnCarrot(escapeStart, true)

# Pozice nohou snehulaka ve svete (spodek spritu)
func _feet() -> Vector2:
	var h = sprite.texture.get_height() if sprite.texture else 0
	return sprite.global_position + Vector2(0, h / 2.0 * sprite.global_scale.y)

# Zacatek utek (po poslednim dialogu): vypne kolizi a interakci, rozdeli sprite
func _startEscape() -> void:
	if escaping or !is_inside_tree():
		return
	escaping = true
	escapeStart = position
	escapeIndex = 1
	$CollisionShape2D.set_deferred("disabled", true)
	$Intereact.set_deferred("monitoring", false)
	# sprite se rozdeli na horni cast (stoji) a spodni kouli (toci se)
	sprite.texture = TOP_TEX
	ball = Sprite2D.new()
	ball.texture = BALL_TEX
	ball.position = BALL_CENTER - TOP_TEX.get_size() / 2.0
	ball.show_behind_parent = true
	sprite.add_child(ball)
	ballRadius = BALL_R * sprite.global_scale.x

# Smaze stromy (tily v treeLayer) kolem bodu nohou
func _clearTreesAt(feet: Vector2) -> void:
	var trees = get_node_or_null(treeLayer) as TileMapLayer
	if trees == null:
		return
	var s = trees.global_scale
	var f = trees.to_local(feet)
	var a = trees.local_to_map(f + Vector2(-clearHalfWidth / s.x, -clearAbove / s.y))
	var c = trees.local_to_map(f + Vector2(clearHalfWidth / s.x, clearBelow / s.y))
	for x in range(a.x, c.x + 1):
		for y in range(a.y, c.y + 1):
			var cell = Vector2i(x, y)
			if trees.get_cell_source_id(cell) != -1:
				trees.erase_cell(cell)

# Po nacteni levelu (snehulak uz utekl) smaze stromy po cele ceste
func _clearWholePath() -> void:
	var feet0 = _feet()
	var size = escapePath.size()
	for i in range(1, size):
		_clearSegment(feet0 + escapePath[i - 1], feet0 + escapePath[i])
	# i usek za koncem cesty, kudy se odkutalel mimo obrazovku
	if size >= 2:
		var last = feet0 + escapePath[size - 1]
		var exitDir = _exitDirection()
		_clearSegment(last, last + exitDir * _exitClearDistance(last, exitDir))

# Smaze stromy po usecce from -> to (kazdych 16 px)
func _clearSegment(from: Vector2, to: Vector2) -> void:
	var n = maxi(1, ceili(from.distance_to(to) / 16.0))
	for k in n + 1:
		_clearTreesAt(from.lerp(to, float(k) / n))

# Interakce (E): vybere dialog podle questu a otevre dialogove okno
func _do():
	if escaping:
		return
	dia = dialogueBox.instantiate()
	# kdyz uz quest bezi, podminky se znovu nekontroluji
	var scarfStarted = scarfQuest and Quests._hasQuest(Quests.SCARF_STARTED)
	if requireTrueFisherman and !scarfStarted and !_isTrueFisherman():
		dia.dialogue = rejectAgainDialogue if rejected else rejectDialogue
		rejected = true
	elif scarfQuest:
		_scarfDialogue()
	else:
		dia.dialogue = afterDialogue if talked else dialogue
		talked = true
	if escapeAfterDialogue:
		escapeAfterDialogue = false
		dia.tree_exited.connect(_startEscape)
	cam.add_child(dia)
	player.canWalk = false

# Sala -> klobouk -> hotovo
func _scarfDialogue() -> void:
	if Quests._hasQuest(Quests.HAT_DONE):
		dia.dialogue = hatAfterDialogue
	elif !Quests._hasQuest(Quests.SCARF_STARTED):
		Quests._setQuest(Quests.SCARF_STARTED)
		dia.dialogue = scarfStartDialogue
	elif !Quests._hasQuest(Quests.SCARF_DONE):
		if Inventory._hasItem(Items.SCARF["name"]):
			Inventory._loseItem({"name" = Items.SCARF["name"], "amount" = 1})
			Quests._setQuest(Quests.SCARF_DONE)
			Quests._setQuest(Quests.HAT_STARTED)
			sprite.texture = load(scarfSprite)
			dia.dialogue = scarfDoneDialogue
		else:
			dia.dialogue = scarfWaitDialogue
	elif !Quests._hasQuest(Quests.HAT_STARTED):
		# save, kde uz byla sala odevzdana, ale quest na klobouk jeste neexistoval
		Quests._setQuest(Quests.HAT_STARTED)
		dia.dialogue = scarfDoneDialogue.slice(1)
	elif Inventory._hasItem(Items.HAT["name"]):
		Inventory._loseItem({"name" = Items.HAT["name"], "amount" = 1})
		Quests._setQuest(Quests.HAT_DONE)
		Inventory._takeGear()   # snehulak ti sebere vsechno krome zakladnich itemu
		sprite.texture = load(hatSprite)
		escapeAfterDialogue = true   # po dialogu utece
		dia.dialogue = hatDoneDialogue
	else:
		dia.dialogue = hatWaitDialogue

# Ma hrac nejlepsi prut, hook i bait z obchodu a aspon 1 rybu od kazdeho druhu v akvarku?
func _isTrueFisherman() -> bool:
	for t in [Items.Type.ROD, Items.Type.HOOK, Items.Type.BAIT]:
		var bestRarity = -1
		var bestName = ""
		for it in Items.SHOP_ITEMS:
			if it["type"] == t and it["rarity"] > bestRarity:
				bestRarity = it["rarity"]
				bestName = it["name"]
		if bestName != "" and !Inventory._hasItem(bestName):
			return false
	for b in Inventory.boosts:
		if b["amount"] < 1:
			return false
	return true
