extends Area2D

# AKTUALNI minihra chytani - zona, kterou hrac zasekava rybu.
# Pruh (fishing_fish.gd) jezdi po liste; E ve chvili, kdy je pruh v zone = zaseknuti.
# Po health zaseknutich je ryba chycena. E mimo zonu = ryba utece.
# V _ready se vybere ryba (podle hooku), modifier (podle baitu), obtiznost
# a sirka zony (podle prutu) a barva pozadi podle rarity.

var rd = RandomNumberGenerator.new()
@onready var fishing = get_parent()
var canCatch = false   # pruh je prave v zone
var areaF              # pohyblivy pruh (fishing_fish.gd)
var tired = 0          # kolikrat uz byla ryba zaseknuta
var health             # kolikrat je potreba zaseknout
var accel              # jak moc pruh po zaseknuti zrychluje
var fish
# vybavene veci hrace (urcuji rybu, modifier a obtiznost)
var rod = Inventory._getRod()
var hook = Inventory._getHook()
var bait = Inventory._getBait()
var rodStats = Inventory._rodStats(rod)

# zvuky minihry: zasah pole = klik, chycena ryba = success, minuti = jeden z failu
const SUCCESS_SOUND = preload("res://assets/sounds/fishing/success.mp3")
const FAIL_SOUNDS = [
	preload("res://assets/sounds/fishing/fail1.mp3"),
	preload("res://assets/sounds/fishing/fail2.mp3"),
]

# Pozadi minihry podle rarity ryby (sedy sprite se nasobi barvou, proto hodnoty > 1)
# common = puvodni, rare = modra, epic = fialova, legendary = zlata
const RARITY_BG = {
	2: Color(0.5, 1.15, 2.5),
	3: Color(1.6, 0.6, 2.4),
	4: Color(2.6, 2.1, 0.35),
}
const QUEST_BG = Color(0.5, 2.2, 0.6)   # quest itemy maji zelene pozadi


func _ready() -> void:
	fish = _getFish(hook)
	# quest snehulaka: misto ryby muze zabrat jeho sala / klobouk
	var questItem = Quests._fishableQuestItem()
	if !questItem.is_empty() and rd.randf() < Quests.QUEST_ITEM_CHANCE:
		fish = questItem.duplicate()

	if fish["type"] == Items.Type.QUEST:
		# quest itemy: stejne tezke jako legendarni ryba (rarity 4), ale o 1 zaseknuti navic
		health = 7
		accel = 4
		fish["amount"] = 1   # quest item jen jednou
	else:
		health = fish["rarity"] + 2
		accel = maxi(1, fish["rarity"])
		_applyModifier()
		# legendarni ryby v akvarku = chytis vic ryb najednou
		# + lepsi prut = sance na rybu navic (Rod2 25 %, Rod3 50 %, Rod4 100 %)
		# * mrkev snehulaka = 50% sance na 2x vic ryb
		fish["amount"] = (1 + Inventory._extraFish() + Inventory._rodExtraFish(rod, rd)) * Inventory._carrotCatchMult(rd)
	health = maxi(1, health - rodStats["pull"])
	scale = Vector2(scale.x * rodStats["zone"], scale.y)
	_rarityColors()


# Modifier ryby (Golden, Big...) podle baitu - meni jmeno, cenu a obtiznost
func _applyModifier() -> void:
	var mod = Inventory._rollModifier(rd, bait)
	fish["species"] = fish["name"]
	fish["mod"] = mod["name"]
	if mod["name"] != "Normal":
		fish["name"] = mod["name"] + " " + fish["name"]
	fish["price"] = maxi(1, roundi(fish["price"] * mod["price"]))
	health = maxi(1, health + mod["health"])
	accel = maxf(1.0, accel + mod["speed"])


func _rarityColors() -> void:
	var bg = fishing.get_node("Bar/Sprite2D")
	if fish["type"] == Items.Type.QUEST:
		bg.modulate = QUEST_BG
		return
	var r = fish.get("rarity", 1)
	bg.modulate = RARITY_BG.get(r, Color(1, 1, 1))
	# u legendary je pozadi zlute -> cerny outline zony, at neni zluta na zlute
	if r == 4:
		get_node("Sprite2D").modulate = Color(0, 0, 0)


# E = pokus o zaseknuti
func _process(_delta: float) -> void:
	if !Input.is_action_just_pressed("intereact"):
		return
	if !canCatch:
		# E mimo zonu -> ryba utekla
		_playOnPlayer(FAIL_SOUNDS[rd.randi() % FAIL_SOUNDS.size()])
		fishing._end()
	elif tired == health:
		# posledni zaseknuti -> ryba je chycena
		_playOnPlayer(SUCCESS_SOUND)
		Inventory._getItem(fish)
		fishing._end()
	else:
		ClickSound.play()
		areaF.visible = false
		# lepsi prut = pruh po kazdem zaseknuti zrychluje min (Rod2 -20 %, Rod3 -40 %, Rod4 -50 %)
		areaF.speed += 5000 * accel * (1.0 - rodStats["slow"])
		tired += 1
		areaF.caught = true
		areaF._restart()

# minihra se hned potom smaze, proto zvuk hraje prehravac hrace (ten zustava)
func _playOnPlayer(sound: AudioStream) -> void:
	fishing.player.audio.stream = sound
	fishing.player.audio.play()


# pruh vjel do zony -> jde zaseknout
func _on_area_entered(area: Area2D) -> void:
	if area.name == "FishArea":
		areaF = area.get_parent()
		canCatch = true


# pruh vyjel ze zony
func _on_area_exited(area: Area2D) -> void:
	if area.name == "FishArea":
		canCatch = false

# Nahodna ryba: nejdriv skupina rarity podle sanci hooku
# (group 0 = common .. 3 = legendary), pak konkretni ryba ve skupine
func _getFish(item: Dictionary) -> Dictionary:
	var chances = Inventory._hookChances(item)   # [legendary, epic, rare], zbytek common
	var roll = rd.randf() * 100.0
	var group = 0
	var sum = 0.0
	for i in chances.size():
		sum += chances[i]
		if roll < sum:
			group = 3 - i
			break
	group = mini(group, Items.FISH.size() - 1)
	return Items.FISH[group][_pickInGroup(Items.FISH[group])].duplicate()

# Ryby s "chance" se vybiraji podle vahy (v %), jinak maji vsechny stejnou sanci
func _pickInGroup(list: Array) -> int:
	var total = 0.0
	for f in list:
		if not f.has("chance"):
			return rd.randi_range(0, list.size() - 1)
		total += f["chance"]
	var roll = rd.randf() * total
	for i in list.size():
		roll -= list[i]["chance"]
		if roll < 0:
			return i
	return list.size() - 1
