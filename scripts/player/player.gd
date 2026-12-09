extends CharacterBody2D

# Hrac: chuze a animace, zvuk kroku, otevirani inventare (I) a pauzovaciho
# menu (ESC) a odchod mimo obrazovku pri transportu.

const PauseMenu = preload("res://scripts/ui/pause_menu.gd")

@export var speed := 1000
@export var walkSounds: Array[AudioStream] = [
	preload("res://assets/sounds/steps/step1.mp3"),
	preload("res://assets/sounds/steps/step2.mp3"),
	preload("res://assets/sounds/steps/step3.mp3"),
	preload("res://assets/sounds/steps/step4.mp3"),
	preload("res://assets/sounds/steps/step5.mp3"),
]
# kroky po dreve (molo) - hraji se, kdyz hrac stoji na dlazdici z WOOD_TILES
# zvuky: Kenney "Impact Sounds", licence CC0 (viz License_Kenney_ImpactSounds.txt)
@export var woodSounds: Array[AudioStream] = [
	preload("res://assets/sounds/steps_wood/footstep_wood_000.ogg"),
	preload("res://assets/sounds/steps_wood/footstep_wood_001.ogg"),
	preload("res://assets/sounds/steps_wood/footstep_wood_002.ogg"),
	preload("res://assets/sounds/steps_wood/footstep_wood_003.ogg"),
	preload("res://assets/sounds/steps_wood/footstep_wood_004.ogg"),
]
@export var stepVolumeDb := 0.0
@export var woodVolumeDb := 0.0
@export var stepInterval := 0.58    # pauza mezi kroky (s); vic = pomalejsi kroky
@onready var audio = get_node("AudioStreamPlayer2D")
@onready var invScene = preload("res://scenes/inventory/inventory.tscn")
@onready var sprite = get_node("AnimatedSprite2D")
@onready var quit = get_node("Quit")
@onready var text = get_node("Label")

# canWalk = false behem dialogu, chytani, inventare...
# fishing = prave chyta (animace s prutem), FISHING_OFFSET_X = posun snimku s prutem
var canWalk := true
var openMenu: Node   # otevreny inventar nebo kolekce (akvarko), jinak null
var lastDir = Vector2.DOWN
var movement
var fishing = false
const FISHING_OFFSET_X = -7

# Skupina "player": podle ni ostatni poznaji hrace (napr. body.is_in_group("player"))
func _enter_tree() -> void:
	add_to_group("player")

# hrac se objevi na Position.pos (nastavuje transport pred zmenou sceny)
func _ready() -> void:
	position = Position.pos
	quit.timeout.connect(_leave)
	# vlastni prehravac na kroky, at se nepere s ostatnimi zvuky hrace
	_setupFootsteps()
	_addSignColliders.call_deferred()

# Cedule (Sprite2D s texturou z EXIT_OBSTACLE_TEXTURES) dostanou kolizi u zeme:
# pas pres sirku cedule dole u sloupku, aby se skrz ne nedalo projit.
# Pridava se az pri spusteni, takze na nastaveni ve scene nezalezi.
func _addSignColliders() -> void:
	for s in _findSigns():
		if s.has_node("SignCollision"):
			continue
		_raiseSortPoint(s, SIGN_SORT_SHIFT)
		var lr: Rect2 = s.get_rect()   # v pixelech spritu (scale spritu se pouzije sam)
		var shape = RectangleShape2D.new()
		shape.size = Vector2(lr.size.x - 4, 11)
		var col = CollisionShape2D.new()
		col.shape = shape
		col.position = Vector2(lr.get_center().x, lr.end.y - 3 - shape.size.y / 2.0)
		var body = StaticBody2D.new()
		body.name = "SignCollision"
		body.add_child(col)
		s.add_child(body)

# Vsechny cedule ve scene (Sprite2D s texturou z EXIT_OBSTACLE_TEXTURES)
func _findSigns() -> Array[Sprite2D]:
	var signs: Array[Sprite2D] = []
	var sceneRoot = get_tree().current_scene if get_tree().current_scene else get_parent()
	if sceneRoot == null:
		return signs
	for s in sceneRoot.find_children("*", "Sprite2D", true, false):
		if s.texture != null and s.texture.resource_path in EXIT_OBSTACLE_TEXTURES:
			signs.append(s)
	return signs

# Pocatek hrace (podle nej se radi pred/za) je ~52 px nad jeho nohama, takze
# i cedule se musi radit podle bodu nad svou patou, jinak by hrac stojici
# pod cedulkou byl vykresleny za ni. Bod razeni se posune nahoru o shift
# a obsah zpatky dolu, takze vizualne se nic nezmeni.
const SIGN_SORT_SHIFT = 60.0

func _raiseSortPoint(s: Sprite2D, shift: float) -> void:
	var holder = s.get_parent()
	var grand = holder.get_parent() if holder else null
	if holder is Node2D and grand is CanvasItem and grand.y_sort_enabled:
		holder.position.y -= shift
		for c in holder.get_children():
			if c is Node2D or c is Control:
				c.position.y += shift
	else:
		s.position.y -= shift
		s.offset.y += shift / s.scale.y

# I = otevrit inventar, R/ESC (quit_inventory) = zavrit otevrene menu
func _process(_delta: float) -> void:
	if is_instance_valid(openMenu):
		if Input.is_action_just_pressed("quit_inventory"):
			openMenu.queue_free()
			openMenu = null
			canWalk = true
	elif Input.is_action_just_pressed("inventory") and canWalk:
		_openMenu(invScene)

# Otevre inventar / kolekci (hrac mezitim nechodi)
func _openMenu(scene: PackedScene) -> void:
	openMenu = scene.instantiate()
	add_child(openMenu)
	openMenu._show()
	canWalk = false

# ESC jako udalost (ne v _process): kdyz je otevreny inventar/kolekce, ESC je jen
# zavre (pres quit_inventory vyse) a menu se neotevre. Kdyz je otevrene pauzovaci
# menu, ESC si vezme ono (set_input_as_handled) a sem uz nedojde.
func _unhandled_input(event: InputEvent) -> void:
	if !event.is_action_pressed("escape") or event.is_echo():
		return
	if is_instance_valid(openMenu):
		return
	if canWalk and !get_tree().paused:
		get_viewport().set_input_as_handled()
		# pauzovaci menu (Continue / Options / Load game / Quit)
		get_tree().current_scene.add_child(PauseMenu.new())
		

# Called every frame. 'delta' is the elapsed time since the previous frame.
# Pohyb sipkami/WASD (nebo automaticka chuze pri odchodu pres transport)
func _physics_process(delta: float) -> void:
	_updateSteps(delta)
	if exiting:
		_exitStep(delta)
		return
	if !canWalk:
		_play_idle(lastDir)
		return
	movement = Input.get_vector("left", "right", "up", "down")
	velocity = movement * speed * delta
	move_and_slide()
	if movement != Vector2.ZERO:
		lastDir = movement
		_play_walk(movement)
	else:
		_play_idle(lastDir)

# Smer jako cast jmena animace ("left", "right", "down", "up"), "" = stoji
func _dirName(direction: Vector2) -> String:
	if direction.x < 0:
		return "left"
	elif direction.x > 0:
		return "right"
	elif direction.y > 0:
		return "down"
	elif direction.y < 0:
		return "up"
	return ""

# Animace chuze podle smeru
func _play_walk(direction: Vector2) -> void:
	var dir = _dirName(direction)
	if dir != "":
		sprite.flip_h = false
		sprite.offset = Vector2.ZERO
		sprite.play("walk_" + dir)

# Animace stani (nebo chytani s prutem)
func _play_idle(direction: Vector2) -> void:
	if fishing:
		# snimek s prutem je sirsi (prut vlevo), posun ho, aby postava zustala na miste;
		# kdyz hrac kouka doprava, snimek se otoci
		sprite.flip_h = lastDir.x > 0
		sprite.offset = Vector2(FISHING_OFFSET_X * (-1 if sprite.flip_h else 1), 0)
		sprite.play("fishing")
		return
	sprite.flip_h = false
	sprite.offset = Vector2.ZERO
	var dir = _dirName(direction)
	if dir != "":
		sprite.play("idle_" + dir)

# ---------------------------------------------------------------------------
# Zvuk kroku ve snehu: kdyz animace chuze dojde na snimek, kde dopadne noha,
# zahraje se nahodny krok (nikdy ne stejny dvakrat po sobe).
# - kroky jdou pres vlastni sbernici "Footsteps" s filtry: oriznuti huceni
#   dole, ztlumeni ostrych vysek (snih zvuk pohlcuje) a mirny kompresor,
#   aby byly vsechny vzorky podobne hlasite
# - leva/prava noha se stridaji (prava o chlup vys a hlasiteji), k tomu
#   nahodna vyska, hlasitost a nepatrne zpozdeni, at to nezni jako stroj
# - 3 prehravace na stridacku, takze se konec jednoho kroku neutne dalsim
const FOOTSTEP_BUS = "Footsteps"
const FOOTSTEP_PLAYERS = 3
var footstepPlayers: Array[AudioStreamPlayer2D] = []
var nextFootPlayer := 0
var lastStep := -1
var rightFoot := false

func _setupFootsteps() -> void:
	_ensureFootstepBus()
	for n in FOOTSTEP_PLAYERS:
		var p = AudioStreamPlayer2D.new()
		p.name = "Footsteps%d" % n
		p.bus = FOOTSTEP_BUS
		add_child(p)
		footstepPlayers.append(p)

# Sbernice se vytvori jen jednou (prezije zmenu sceny)
func _ensureFootstepBus() -> void:
	if AudioServer.get_bus_index(FOOTSTEP_BUS) != -1:
		return
	var idx = AudioServer.bus_count
	AudioServer.add_bus(idx)
	AudioServer.set_bus_name(idx, FOOTSTEP_BUS)
	AudioServer.set_bus_send(idx, "Master")
	# pryc hluboke duneni / prasknuti mikrofonu
	var hp = AudioEffectHighPassFilter.new()
	hp.cutoff_hz = 110.0
	AudioServer.add_bus_effect(idx, hp)
	# ztlumit syceni a ostre vysky -> mekci, "vatovy" snih
	var lp = AudioEffectLowPassFilter.new()
	lp.cutoff_hz = 5200.0
	lp.resonance = 0.4
	AudioServer.add_bus_effect(idx, lp)
	# trochu zvednout stredy, kde je to "krupani" snehu
	var eq = AudioEffectEQ6.new()
	eq.set_band_gain_db(0, -2.0)   # 32 Hz
	eq.set_band_gain_db(1, -1.0)   # 100 Hz
	eq.set_band_gain_db(2, 1.5)    # 320 Hz  (telo kroku)
	eq.set_band_gain_db(3, 2.5)    # 1 kHz   (krupani)
	eq.set_band_gain_db(4, 0.0)    # 3.2 kHz
	eq.set_band_gain_db(5, -4.0)   # 10 kHz
	AudioServer.add_bus_effect(idx, eq)
	# srovnat hlasitost jednotlivych vzorku
	var comp = AudioEffectCompressor.new()
	comp.threshold = -16.0
	comp.ratio = 3.0
	comp.attack_us = 2000.0
	comp.release_ms = 120.0
	comp.gain = 2.0
	AudioServer.add_bus_effect(idx, comp)

# Kroky jdou podle casovace (ne podle snimku animace), takze pauzu mezi nimi
# urcuje stepInterval. Prvni krok zazni kratce po rozejiti.
const FIRST_STEP_DELAY = 0.12
var stepTimer := FIRST_STEP_DELAY

func _updateSteps(delta: float) -> void:
	if !sprite.animation.begins_with("walk") or !sprite.is_playing():
		stepTimer = FIRST_STEP_DELAY
		return
	stepTimer -= delta
	if stepTimer <= 0.0:
		_play_step()
		stepTimer += stepInterval

# Dlazdice mola: tileSet.png, atlas (5,0). Pri dalsich drevenych dlazdicich
# je staci pridat sem.
const WOOD_TILESET = "res://assets/sprites/world/tileSet.png"
const WOOD_TILES = [Vector2i(5, 0)]

# Stoji hrac nohama na drevu? Kontroluje dlazdici pod stredem nohou
# (CollisionShape2D) ve vsech TileMapLayer ve scene.
func _onWood() -> bool:
	var sceneRoot = get_tree().current_scene
	if sceneRoot == null:
		return false
	var feet: Vector2 = get_node("CollisionShape2D").global_position
	for layer in sceneRoot.find_children("*", "TileMapLayer", true, false):
		if layer.tile_set == null or !layer.enabled:
			continue
		var cell = layer.local_to_map(layer.to_local(feet))
		var src = layer.get_cell_source_id(cell)
		if src == -1:
			continue
		var atlas = layer.tile_set.get_source(src) as TileSetAtlasSource
		if atlas == null or atlas.texture == null or atlas.texture.resource_path != WOOD_TILESET:
			continue
		if layer.get_cell_atlas_coords(cell) in WOOD_TILES:
			return true
	return false

# Zahraje nahodny zvuk kroku (snih nebo drevo podle povrchu)
func _play_step() -> void:
	if footstepPlayers.is_empty():
		return
	var wood = _onWood() and !woodSounds.is_empty()
	var sounds = woodSounds if wood else walkSounds
	if sounds.is_empty():
		return
	var i = randi() % sounds.size()
	if sounds.size() > 1 and i == lastStep:
		i = (i + 1 + randi() % (sounds.size() - 1)) % sounds.size()
	lastStep = i
	rightFoot = !rightFoot
	var p = footstepPlayers[nextFootPlayer]
	nextFootPlayer = (nextFootPlayer + 1) % footstepPlayers.size()
	p.stream = sounds[i]
	# snehove filtry jen na snih, drevo jde rovnou do Master
	p.bus = &"Master" if wood else StringName(FOOTSTEP_BUS)
	var footPitch = 1.03 if rightFoot else 0.97
	var spread = 0.05 if wood else 0.08
	p.pitch_scale = footPitch * randf_range(1.0 - spread, 1.0 + spread * 0.6)
	var baseDb = woodVolumeDb if wood else stepVolumeDb
	p.volume_db = baseDb + randf_range(-3.0, 0.0) + (0.0 if rightFoot else -1.0)
	# nepatrne zpozdeni (0-25 ms), at kroky nejsou presne v rytmu snimku
	var delay = randf_range(0.0, 0.025)
	if delay > 0.005:
		get_tree().create_timer(delay).timeout.connect(p.play)
	else:
		p.play()

# ---------------------------------------------------------------------------
# Odchod pres transport: kamera zustane stat a postava dojde smerem, kterym
# sla, az mimo obrazovku. Pak se zavola done (zmena sceny).
var exiting = false
var exitDir = Vector2.RIGHT
var exitDone: Callable
var exitTime = 0.0
const EXIT_MAX_TIME = 6.0   # pojistka, kdyby postava z obrazovky nikdy neodesla

# forcedDir = pevny smer odchodu z transportu (Vector2.ZERO = podle chuze)
# target = stred zony transportu, rozhoduje pri sikme chuzi
func _walkOffScreen(done: Callable, forcedDir := Vector2.ZERO, target = null) -> void:
	if exiting:
		return
	exiting = true
	exitDone = done
	exitTime = 0.0
	canWalk = false
	# jen ciste smery (vlevo/vpravo/nahoru/dolu), podle toho, kam hrac sel
	var d = movement if movement != null and movement != Vector2.ZERO else lastDir
	var ax = absf(d.x)
	var ay = absf(d.y)
	if forcedDir != Vector2.ZERO:
		exitDir = forcedDir.normalized()
	elif absf(ax - ay) < 0.3 and target != null:
		# sikmo: vyber osu, ve ktere je zona od hrace dal (tam vede vchod)
		var off: Vector2 = target - global_position
		if absf(off.x) > absf(off.y):
			exitDir = Vector2(signf(d.x if d.x != 0 else off.x), 0)
		else:
			exitDir = Vector2(0, signf(d.y if d.y != 0 else off.y))
	elif ax >= ay:
		exitDir = Vector2(signf(d.x), 0)
	else:
		exitDir = Vector2(0, signf(d.y))
	if exitDir == Vector2.ZERO:
		exitDir = Vector2.RIGHT
	lastDir = exitDir
	# kamera se odpoji od hrace a zustane, kde je
	var cam = get_node("Camera2D")
	var center = cam.get_screen_center_position()
	cam.position_smoothing_enabled = false
	cam.top_level = true
	cam.global_position = center
	get_node("CollisionShape2D").set_deferred("disabled", true)
	_collectExitObstacles()

# Jeden krok automaticke chuze; mimo obrazovku = zavola se exitDone
func _exitStep(delta: float) -> void:
	var step = speed * delta
	var move = _exitAvoid(step)
	# animace podle prevladajiciho smeru (pri obchazeni jde bokem)
	_play_walk(Vector2(move.x, 0) if absf(move.x) >= absf(move.y) else Vector2(0, move.y))
	velocity = move * step
	move_and_slide()
	exitTime += delta
	if !_isOnScreen() or exitTime > EXIT_MAX_TIME:
		exiting = false
		exitDone.call()

# ---------------------------------------------------------------------------
# Obchazeni prekazek pri odchodu (napr. cedule). Prekazka = kazdy Sprite2D
# s texturou z EXIT_OBSTACLE_TEXTURES (cedule se tak najdou samy, bez skupin),
# nebo uzel ve skupine "exit_obstacle" (obdelnik se vezme z jeho Sprite2D).
# Kdyz by nohy hrace (CollisionShape2D) vesly do prekazky, hrac ukroci bokem
# na tu stranu, kde je to bliz, a pak pokracuje dal smerem exitDir.
const EXIT_LOOKAHEAD = 60.0   # jak daleko dopredu hrac "kouka" (px)
const EXIT_MARGIN = 6.0       # odstup od prekazky (px)
const EXIT_OBSTACLE_TEXTURES = ["res://assets/sprites/world/signSprite.png"]
var exitObstacles: Array[Rect2] = []

func _collectExitObstacles() -> void:
	exitObstacles.clear()
	var sprites = _findSigns()
	for n in get_tree().get_nodes_in_group("exit_obstacle"):
		var spr: Sprite2D = n if n is Sprite2D else null
		if spr == null:
			for c in n.get_children():
				if c is Sprite2D:
					spr = c
					break
		if spr != null and !(spr in sprites):
			sprites.append(spr)
	for spr in sprites:
		if spr.texture != null and spr.is_visible_in_tree():
			var lr = spr.get_rect()
			var a = spr.global_transform * lr.position
			var b = spr.global_transform * lr.end
			var r = Rect2(Vector2(minf(a.x, b.x), minf(a.y, b.y)), (b - a).abs())
			exitObstacles.append(r.grow(EXIT_MARGIN))

# Obdelnik nohou hrace, kdyby stal na pozici at
func _feetRect(at: Vector2) -> Rect2:
	var cs: CollisionShape2D = get_node("CollisionShape2D")
	var size = Vector2(20, 20)
	if cs.shape is RectangleShape2D:
		size = cs.shape.size
	size *= cs.global_scale.abs()
	return Rect2(at + (cs.global_position - global_position) - size / 2.0, size)

# Smer (delka 1) pro tento krok: exitDir, nebo ukrok bokem kolem prekazky
func _exitAvoid(step: float) -> Vector2:
	var feet = _feetRect(global_position)
	var ahead = feet.merge(Rect2(feet.position + exitDir * EXIT_LOOKAHEAD, feet.size))
	var perp = Vector2(absf(exitDir.y), absf(exitDir.x))   # osa kolma na smer odchodu
	for r in exitObstacles:
		if !ahead.intersects(r):
			continue
		# kolik chybi do volna na jednu a na druhou stranu (po kolme ose)
		var f0 = feet.position.dot(perp)
		var f1 = (feet.position + feet.size).dot(perp)
		var o0 = r.position.dot(perp)
		var o1 = (r.position + r.size).dot(perp)
		var side = 1.0 if (o1 - f0) <= (f1 - o0) else -1.0
		var dir = perp * side
		# kdyz je jeste misto, jde sikmo (vypada to prirozeneji), jinak jen bokem
		var diag = (dir + exitDir * 0.5).normalized()
		var next = Rect2(feet.position + diag * step, feet.size)
		return dir if next.intersects(r) else diag
	return exitDir

# Je postava jeste videt na obrazovce?
func _isOnScreen() -> bool:
	var vp = get_viewport()
	var screen = vp.get_canvas_transform().affine_inverse() * vp.get_visible_rect()
	var tex = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	var size = (tex.get_size() if tex else Vector2(64, 64)) * sprite.global_scale.abs()
	var r = Rect2(sprite.global_position + sprite.offset * sprite.global_scale - size / 2.0, size)
	return screen.intersects(r)

# Timer Quit: schova napis (Label) nad hracem
func _leave() -> void:
	text.visible = false
