extends Control

# Dialogove okno. Kazdy radek dialogu je jeden String ve tvaru "mluvci: text",
# napr. "snowman: My scarf!". Oblicej a hlas se vezmou ze SPEAKERS podle mluvciho.
# Radek bez znameho mluvciho se ukaze bez obliceje a bez zvuku.

# Zvuk psani textu: kratky "blip" pri kazdem objevenem pismenu (jako v OneShot).
# Hlas mluvciho = vyska toho blipu (pitch_scale), "" = bez zvuku.
const TEXT_BLIP = "res://assets/sounds/dialogue/text_blip.wav"
const CHAR_TIME = 0.035   # psaci stroj: sekund na jedno pismeno
const PLAYER_VOICE = 1.0
const SNOWMAN_VOICE = 0.9
const NPC_VOICE = 0.95
const BLIP_EVERY = 1     # tik u kazdeho pismena (jako OneShot)
const PITCH_JITTER = 0.0    # stale stejny tik, zadna nahodna vyska
# pauza (v sekundach) po interpunkci - text se na chvili zastavi jako v OneShot
const PAUSES = {".": 0.35, "!": 0.35, "?": 0.35, ",": 0.15, "…": 0.4, ":": 0.2}

# mluvci: [obrazek obliceje, hlas ("" = bez zvuku)]
const SPEAKERS = {
	"player": ["res://assets/sprites/characters/player/playerFace.png", PLAYER_VOICE],
	"snowman": ["res://assets/sprites/characters/npc/snowman/snowmanFace.png", SNOWMAN_VOICE],
	# placeholder obliceje (hrac s ruznymi vyrazy)
	"player_normal": ["res://assets/sprites/placeholders/dialogue/PlaceholderPlayerHeadNormal.png", PLAYER_VOICE],
	"player_happy": ["res://assets/sprites/placeholders/dialogue/PlaceholderPlayerHeadHappy.png", PLAYER_VOICE],
	"player_happier": ["res://assets/sprites/placeholders/dialogue/PlaceholderPlayerHeadHappier.png", PLAYER_VOICE],
	"player_sad": ["res://assets/sprites/placeholders/dialogue/PlaceholderPlayerHeadSad.png", PLAYER_VOICE],
	# placeholder NPC
	"npc_normal": ["res://assets/sprites/placeholders/dialogue/PlaceholderNpcHeadNormal.png", NPC_VOICE],
	"npc_happier": ["res://assets/sprites/placeholders/dialogue/PlaceholderNpcHeadHappier.png", NPC_VOICE],
	"npc_sad": ["res://assets/sprites/placeholders/dialogue/PlaceholderNpcHeadSad.png", NPC_VOICE],
	"npc_angry": ["res://assets/sprites/placeholders/dialogue/PlaceholderNpcHeadAngry.png", NPC_VOICE],
	"npc_smug": ["res://assets/sprites/placeholders/dialogue/PlaceholderNpcHeadSmug.png", NPC_VOICE],
}

# Oblicej snehulaka podle questu: bez saly -> se salou -> se salou a kloboukem
const SNOWMAN_FACE_NO_SCARF = "res://assets/sprites/characters/npc/snowman/snowmanFaceNoScarf.png"
const SNOWMAN_FACE_HAT = "res://assets/sprites/characters/npc/snowman/snowmanFaceHat.png"

func _faceFor(path: String) -> String:
	if path != SPEAKERS["snowman"][0]:
		return path
	if Quests._hasQuest(Quests.HAT_DONE):
		return SNOWMAN_FACE_HAT
	if Quests._hasQuest(Quests.SCARF_DONE):
		return path   # snowmanFace.png = se salou
	return SNOWMAN_FACE_NO_SCARF

# label = text, face = obrazek mluvciho, audio = hlas
# player = hrac (dialog je pod jeho kamerou: Player/Camera2D/DialogueBox)
@onready var label = get_node("Label")
@onready var player = get_parent().get_parent()
@onready var face = get_node("Face")
@onready var audio = get_node("AudioStreamPlayer2D")

# radky dialogu - nastavi je ten, kdo dialog vytvori (NPC, mrkev...)
var dialogue: Array[String]
var index = 0   # prave zobrazeny radek
var wait = 0.0       # odpocet do dalsiho pismena
var voice = 1.0      # vyska blipu aktualniho mluvciho (0 = ticho)
var shown = 0        # kolik pismen uz je odkryto (kvuli blipum)
var rng = RandomNumberGenerator.new()

# z_index = dialog je vzdy nad vsim ostatnim
func _ready() -> void:
	z_index = 4096
	audio.stream = load(TEXT_BLIP)
	audio.max_polyphony = 4   # blipy se muzou lehce prekryvat
	_showLine(0)

# E (intereact) = dalsi radek, skip = hned dopsat radek
func _process(delta: float) -> void:
	_typeStep(delta)
	if Input.is_action_just_pressed("intereact"):
		if label.visible_ratio < 1:
			_finishLine()   # text se jeste pise -> dopsat ho najednou
		else:
			_showLine(index + 1)
	elif Input.is_action_just_pressed("skip"):
		_finishLine()

# Ukaze radek i (za poslednim radkem se okno zavre)
func _showLine(i: int) -> void:
	index = i
	if i >= dialogue.size():
		if player != null and "canWalk" in player:
			player.canWalk = true
		queue_free()
		return
	var line = dialogue[i]
	var speaker = []
	var colon = line.find(": ")
	# rozdeleni "mluvci: text" -> mluvci (oblicej + hlas) a samotny text
	if colon > 0 and SPEAKERS.has(line.left(colon)):
		speaker = SPEAKERS[line.left(colon)]
		line = line.substr(colon + 2)
	label.text = line
	face.texture = load(_faceFor(speaker[0])) if speaker else null
	# bez znameho mluvciho stejne blip (titulky, zpravy), jen normalni vyska
	voice = 1.0
	if speaker:
		voice = speaker[1] if speaker[1] is float else 0.0
	# psaci stroj: text se postupne odkryva pismeno po pismenu
	shown = 0
	wait = 0.0
	label.visible_characters = 0

# Psaci stroj: odkryva pismena jedno po druhem, u kazdeho tikne,
# po interpunkci chvili pocka (PAUSES)
func _typeStep(delta: float) -> void:
	if shown >= label.text.length() or label.visible_characters < 0:
		return
	wait -= delta
	while wait <= 0 and shown < label.text.length():
		var c = label.text[shown]
		shown += 1
		label.visible_characters = shown
		if voice > 0 and shown % BLIP_EVERY == 0 and not c in " .,!?-…'\"":
			audio.pitch_scale = voice + rng.randf_range(-PITCH_JITTER, PITCH_JITTER)
			audio.play()
		# pauza jen kdyz po interpunkci nasleduje mezera / konec (ne "3.5")
		var nextC = label.text[shown] if shown < label.text.length() else " "
		wait += PAUSES[c] if PAUSES.has(c) and nextC == " " else CHAR_TIME

# Zastavi psaci stroj a ukaze cely radek najednou
func _finishLine() -> void:
	shown = label.text.length()
	label.visible_ratio = 1
