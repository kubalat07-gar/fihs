extends Node

# Autoload "Inventory": inventar hrace, penize, akvarko (boosty), modifiery ryb,
# staty prutu/hooku/baitu, ceny a texty do info oken.
# Efekty na ikonach ryb jsou v mod_effects.gd, rozmisteni UI v ui/ui_helpers.gd.
#
# Sekce: 1. inventar a penize  2. vybaveni  3. modifiery ryb  4. akvarko
#        5. mrkev snehulaka  6. staty prutu a hooku  7. texty do info oken


# ===========================================================================
# 1. Inventar a penize

# Inventar hrace. Na zacatku startovni (aby sel spustit level primo z editoru),
# nova hra ho nastavi znovu v startgame.gd, nacteni hry ze savu v load_game.gd.
var inv: Array = Items.START_INV.duplicate(true)

# Penize nejsou item v inventari, ale samostatne cislo (uklada se v Save.data.money).
var money: int = 0

# Kolik ma hrac penez
func _money() -> int:
	return money

func _addMoney(n: int) -> void:
	money += n

# Zaplati n; kdyz nema dost, nic nezaplati a vrati false
func _spendMoney(n: int) -> bool:
	if n > money:
		return false
	money -= n
	return true

# Po nacteni savu: penize ze savu + stary save, kde byly penize jako item
# v inventari -> presunou se do money a item zmizi
func _loadMoney(saved) -> void:
	money = int(saved) if typeof(saved) in [TYPE_INT, TYPE_FLOAT] else 0
	for i in range(inv.size() - 1, -1, -1):
		if inv[i].get("name", "") == Items.MONEY["name"]:
			money += int(inv[i].get("amount", 0))
			inv.remove_at(i)

# Prida item do inventare (kdyz uz tam je, jen zvysi pocet)
func _getItem(item: Dictionary) -> void:
	# stary kod / odmeny, ktere davaji "Money" jako item -> jen pricist penize
	if item["name"] == Items.MONEY["name"]:
		money += item["amount"]
		return
	for it in inv:
		if it["name"] == item["name"]:
			it["amount"] += item["amount"]
			return
	inv.append(item.duplicate())
	inv.sort_custom(_sortInv)

# Odebere item["amount"] kusu; kdyz dojdou, item z inventare zmizi
func _loseItem(item: Dictionary) -> void:
	if item["name"] == Items.MONEY["name"]:
		money = maxi(0, money - item["amount"])
		return
	for i in inv.size():
		if inv[i]["name"] == item["name"]:
			if inv[i]["amount"] > item["amount"]:
				inv[i]["amount"] -= item["amount"]
			elif inv[i]["amount"] == item["amount"]:
				inv.remove_at(i)
			return

# Razeni inventare: podle typu (pruty, hooky...), pak podle rarity
func _sortInv(a, b) -> bool:
	if a["type"] != b["type"]:
		return a["type"] < b["type"]
	return a["rarity"] < b["rarity"]

# Ma hrac v inventari item s timto jmenem?
func _hasItem(item: String) -> bool:
	return inv.any(func(it): return it["name"] == item)

# Nejlevnejsi ryba daneho druhu v inventari (tu dava + v akvarku), {} = zadna
func _cheapestFish(species: String) -> Dictionary:
	var best = {}
	for it in inv:
		if it.get("type", -1) == Items.Type.FISH and _species(it) == species:
			if best.is_empty() or it["price"] < best["price"]:
				best = it
	return best

# Zakladni itemy ze startu hry - ty ti snehulak nevezme
const BASIC_ITEMS = ["Money", "Rod", "Hook", "Bread", "Carrot"]

# Snehulak ti po poslednim questu sebere vsechno krome zakladnich itemu,
# penize da na 0 a zakladni prut / hook / bait se zase vybavi
func _takeGear() -> void:
	for i in range(inv.size() - 1, -1, -1):
		if !(inv[i]["name"] in BASIC_ITEMS):
			inv.remove_at(i)
	for it in inv:
		if it["type"] in GEAR_TYPES:
			it["equipped"] = true
	money = 0
	inv.sort_custom(_sortInv)


# ===========================================================================
# 2. Vybaveni (prut / hook / bait)

const GEAR_TYPES = [Items.Type.ROD, Items.Type.HOOK, Items.Type.BAIT]

# Prut / hook / bait, ktery hrac pouziva: ten s "equipped" = true (vybrany kliknutim
# v inventari), jinak nejlepsi z inventare (prut podle statu, hook a bait podle rarity)
func _getEquipped(t: int) -> Dictionary:
	var best = {"rarity" = -1}
	var bestScore = -INF
	for it in inv:
		if it["type"] == t:
			if it.get("equipped", false):
				return it
			var score = _rodScore(it) if t == Items.Type.ROD else float(it["rarity"])
			if score > bestScore:
				best = it
				bestScore = score
	return best

func _getRod() -> Dictionary:
	return _getEquipped(Items.Type.ROD)

func _getHook() -> Dictionary:
	return _getEquipped(Items.Type.HOOK)

func _getBait() -> Dictionary:
	return _getEquipped(Items.Type.BAIT)

# Vybere prut / hook / bait k pouzivani (ulozi se se savem, protoze je primo v inventari)
func _equipItem(item: Dictionary) -> void:
	var t = item.get("type", -1)
	for it in inv:
		if it["type"] == t:
			it["equipped"] = it["name"] == item.get("name", "")

# Je to prut / hook / bait, ktery hrac prave pouziva? (kvuli zlutemu obrysu)
func _isEquipped(item: Dictionary) -> bool:
	var t = item.get("type", -1)
	if t not in GEAR_TYPES:
		return false
	return item.get("name", "") == _getEquipped(t).get("name", "")


# ===========================================================================
# 3. Modifiery ryb

# chance = sance v % (soucet 100), price = nasobic ceny,
# health = kolikrat navic musis zaseknout, speed = rychlost ryby navic,
# size = velikost ikony v inventari (bez size = normalni)
const MODIFIERS = [
	{"name" = "Normal", "chance" = 40.0, "price" = 1.0, "health" = 0, "speed" = 0, "ref" = "res://assets/sprites/placeholders/items/PlaceHolderA.png"},
	{"name" = "Small", "chance" = 18.0, "price" = 0.7, "health" = -1, "speed" = 0, "size" = 0.5, "ref" = "res://assets/sprites/placeholders/items/PlaceHolderB.png"},
	{"name" = "Big", "chance" = 14.0, "price" = 1.3, "health" = 1, "speed" = 0, "size" = 0.9, "ref" = "res://assets/sprites/placeholders/items/PlaceHolderC.png"},
	{"name" = "Large", "chance" = 9.0, "price" = 1.6, "health" = 1, "speed" = 0.5, "size" = 1.05, "ref" = "res://assets/sprites/placeholders/items/PlaceHolderA.png"},
	{"name" = "Huge", "chance" = 4.0, "price" = 2.5, "health" = 2, "speed" = 0.5, "size" = 1.25, "ref" = "res://assets/sprites/placeholders/items/PlaceHolderB.png"},
	{"name" = "Fire", "chance" = 5.0, "price" = 2.0, "health" = 0, "speed" = 1, "ref" = "res://assets/sprites/placeholders/items/PlaceHolderC.png"},
	{"name" = "Frozen", "chance" = 5.0, "price" = 2.0, "health" = 1, "speed" = -1, "ref" = "res://assets/sprites/placeholders/items/PlaceHolderA.png"},
	{"name" = "Shiny", "chance" = 3.0, "price" = 3.0, "health" = 0, "speed" = 0.5, "ref" = "res://assets/sprites/placeholders/items/PlaceHolderB.png"},
	{"name" = "Golden", "chance" = 2.0, "price" = 5.0, "health" = 1, "speed" = 1, "ref" = "res://assets/sprites/placeholders/items/PlaceHolderC.png"},
]

# Sance na modifier (v %, bez boostu z akvarka) podle spritu baitu.
# Bait, ktery tu neni (nebo zadny bait), = puvodni sance z MODIFIERS.
const BAIT_MOD_BY_REF = {
	"res://assets/sprites/items/baits/bait1.png": 20.0,   # chleba
	"res://assets/sprites/items/baits/bait2.png": 50.0,   # rybicka
	"res://assets/sprites/items/baits/bait3.png": 70.0,   # cerv
	"res://assets/sprites/items/baits/bait4.png": 85.0,   # zlata zizala
}

# Druh ryby bez modifieru ("Golden Cod" -> "Cod")
func _species(item: Dictionary) -> String:
	if item.has("species"):
		return item["species"]
	var n = item.get("name", "")
	var mod = item.get("mod", "Normal")
	if mod != "Normal" and n.begins_with(mod + " "):
		return n.substr(mod.length() + 1)
	return n

# Soucet sanci vsech modifieru krome Normal
func _otherModsChance() -> float:
	var s = 0.0
	for m in MODIFIERS:
		if m["name"] != "Normal":
			s += m["chance"]
	return s

# Vaha modifieru m pri losovani s timto baitem
# aq = false -> bez boostu z akvarka (zakladni hodnota itemu do info okna)
func _modChance(m: Dictionary, bait: Dictionary, aq: bool = true) -> float:
	var baitChance = BAIT_MOD_BY_REF.get(bait.get("ref", ""), -1.0)
	if m["name"] == "Normal":
		if baitChance < 0:
			return m["chance"]
		# vaha Normal tak, aby ostatni modifiery mely dohromady presne baitChance %
		return _otherModsChance() * (100.0 - baitChance) / baitChance
	# + stesti z milestonu v akvarku
	return m["chance"] * ((1.0 + _aqBoost("mod")) if aq else 1.0)

# Nahodny modifier podle vah z _modChance (lepsi bait = vetsi sance na modifier)
func _rollModifier(rd: RandomNumberGenerator, bait: Dictionary = {}) -> Dictionary:
	var total = 0.0
	for m in MODIFIERS:
		total += _modChance(m, bait)
	var roll = rd.randf() * total
	for m in MODIFIERS:
		roll -= _modChance(m, bait)
		if roll < 0:
			return m
	return MODIFIERS[0]

# Sance v %, ze ryba bude mit modifier (neco jineho nez Normal) s timto baitem
func _baitModChance(bait: Dictionary, aq: bool = true) -> float:
	var total = 0.0
	var normal = 0.0
	for m in MODIFIERS:
		var c = _modChance(m, bait, aq)
		total += c
		if m["name"] == "Normal":
			normal = c
	return (1.0 - normal / total) * 100.0


# ===========================================================================
# 4. Akvarko: jeden boost (slot) pro kazdy druh ryby z Items.FISH (14 ryb)

var boosts: Array = _makeBoosts()

# Boosty ryb v akvarku (za kazdy level ryby):
#   "rarity" = vetsi sance na rare/epic/legendary
#   "mod"    = vetsi sance na modifiery (ne Normal)
#   "price"  = vyssi prodejni cena vsech ryb (v %)
#   "extra"  = ryba navic pri kazdem chyceni (legendarni)
# Navic kazda ryba zvedne $ cenu sama sebe (OWN_PRICE podle rarity, za kazdy level).
const BOOST_KIND = {
	"Cod": ["price"], "Salmon": ["rarity"], "Carp": ["mod"], "Angry Fish": ["rarity"], "Catfish": ["price"],
	"Nemo": ["mod"], "Purple Fish": ["price"], "Blue Fish": ["rarity"], "Pink Fish": ["mod"],
	"Long Snout Cod": ["price", "rarity"], "Red Hunter Fish": ["mod", "price"], "Obsidian Fish": ["rarity", "mod"],
	"King Fish": ["extra"],
	"Skeleton Fish": ["rarity", "mod", "price"],   # legendarni - boosti vsechny 3 staty
}
# Kolik da jeden level daneho boostu, podle rarity ryby
const BOOST_PER_LEVEL = {
	1: {"rarity": 0.05, "mod": 0.05, "price": 0.20, "extra": 1},   # common: +5 %, +5 %, +20 %
	2: {"rarity": 0.07, "mod": 0.07, "price": 0.25, "extra": 1},   # rare: o neco silnejsi
	3: {"rarity": 0.07, "mod": 0.07, "price": 0.25, "extra": 1},   # epic: stejne jako rare, jen 2 boosty
	4: {"rarity": 0.09, "mod": 0.09, "price": 0.30, "extra": 1},   # legendary: jeste lepsi
}
# +$ k cene jen te konkretni ryby za kazdy level, podle rarity (1 common .. 4 legendary)
const OWN_PRICE = {1: 1, 2: 2, 3: 4, 4: 10}
const BOOST_LABEL = {"rarity": "Rarity", "mod": "Mod luck", "price": "Price", "extra": "Extra fish"}

# Milestony: pri tolika rybach jednoho druhu = +1 level
const AQ_MILESTONES = [1, 3, 10, 20]
const AQ_COMMON_MILESTONES = [1, 3, 10, 20, 50]   # common ryby maji navic milestone za 50
const AQ_LEGEND_MILESTONES = [1, 5, 10]           # legendarni ryby (King Fish, Skeleton Fish)

# Vytvori prazdne akvarko (level 0) - jeden zaznam pro kazdou rybu z Items.FISH
func _makeBoosts() -> Array:
	var list = []
	for group in Items.FISH:
		for f in group:
			list.append({"name" = f["name"] + " Boost", "fish" = f["name"], "rarity" = f["rarity"], "kinds" = BOOST_KIND.get(f["name"], ["price"]), "boost" = 0, "level" = 0, "ref" = f["ref"], "amount" = 0, "next" = 1})
	return list

# Kolik da jeden level boostu u ryby dane rarity
func _perLevel(kind: String, rarity: int) -> float:
	return BOOST_PER_LEVEL.get(rarity, BOOST_PER_LEVEL[1])[kind]

# Kolik $ pridava jeden level akvarka k cene te ryby
func _ownPrice(b: Dictionary) -> int:
	return OWN_PRICE.get(b.get("rarity", 1), 1)

# Celkovy boost daneho druhu ze vsech ryb v akvarku
func _aqBoost(kind: String) -> float:
	var total = 0.0
	for b in boosts:
		if kind in b.get("kinds", []):
			total += _perLevel(kind, b.get("rarity", 1)) * b["level"]
	return total

# Kolik ryb navic hrac chyti pri kazdem uspesnem chyceni
func _extraFish() -> int:
	return int(_aqBoost("extra"))

# Boost (slot v akvarku) pro druh ryby
func _getBoost(item: Dictionary) -> Dictionary:
	var sp = _species(item)
	for b in boosts:
		if b.get("fish", "") == sp:
			return b
	return {"boost" = 0, "level" = 0, "amount" = 0, "next" = AQ_MILESTONES[0]}

func _milestones(b: Dictionary) -> Array:
	match b.get("rarity", 0):
		1:
			return AQ_COMMON_MILESTONES
		4:
			return AQ_LEGEND_MILESTONES
	return AQ_MILESTONES

# Prepocita level, boost a dalsi milestone podle poctu ryb (next = -1 -> max level)
func _updateBoost(b: Dictionary) -> void:
	var ms = _milestones(b)
	var lvl = 0
	for m in ms:
		if b["amount"] >= m:
			lvl += 1
	b["level"] = lvl
	b["boost"] = lvl * _ownPrice(b)
	b["next"] = ms[lvl] if lvl < ms.size() else -1

# Da jednu rybu z inventare do akvarka
func _addToAquarium(fish: Dictionary) -> void:
	var b = _getBoost(fish)
	if b["next"] <= 0:
		return   # max level - dalsi ryby uz se nepridavaji
	b["amount"] += 1
	_updateBoost(b)
	_loseItem({"name" = fish["name"], "amount" = 1})

# Nacteni boostu ze savu - stare boosty (modifiery, Group A/B/C) se zahodi
func _loadBoosts(saved) -> void:
	boosts = _makeBoosts()
	if typeof(saved) != TYPE_ARRAY:
		return
	for s in saved:
		for b in boosts:
			if s.get("name", "") == b["name"]:
				# level se prepocita podle poctu ryb (stary save mel milestony po 5)
				b["amount"] = s.get("amount", 0)
				_updateBoost(b)

# Prodejni cena vcetne boostu z akvarka (item["price"] se nemeni):
# (cena s modifierem + vlastni $ boost druhu) * (1 + % boost ceny z akvarka) * mrkev
func _sellPrice(item: Dictionary) -> int:
	var p = item.get("price", 0)
	if item.get("type", -1) == Items.Type.FISH:
		p += _getBoost(item)["boost"]
		p = roundi(p * (1.0 + _aqBoost("price")))
		p = roundi(p * _carrotPriceMult())
	return p


# ===========================================================================
# 5. Mrkev snehulaka (sebrana po jeho utek):
# 50% sance na dvojnasobek ryb pri chyceni a 1.5x vyssi cena ryb

const CARROT_DOUBLE_CHANCE = 0.5
const CARROT_PRICE_MULT = 1.5

func _hasCarrot() -> bool:
	return Quests._hasQuest(Quests.CARROT_PICKED)

# Prida mrkev do inventare, pokud ji hrac sebral a jeste ji tam nema (i pro stare savy)
func _giveCarrot() -> void:
	if inv != null and _hasCarrot() and !_hasItem(Items.CARROT["name"]):
		_getItem(Items.CARROT)

func _carrotPriceMult() -> float:
	return CARROT_PRICE_MULT if _hasCarrot() else 1.0

# Kolikrat se vynasobi pocet chycenych ryb (2 = dvojnasobek, s 50% sanci)
func _carrotCatchMult(rd: RandomNumberGenerator) -> int:
	return 2 if _hasCarrot() and rd.randf() < CARROT_DOUBLE_CHANCE else 1


# ===========================================================================
# 6. Staty prutu a hooku

# Pruty podle jmena: zone = sirka zony pri chytani, pull = o kolik min zaseknuti,
# slow = o kolik mene cerveny pruh v minihre zrychluje po zaseknuti (0.2 = o 20 %)
# multi = sance chytit o 1 rybu navic (0.1 = 10 %)
const ROD_STATS = {
	"Rod": {"zone" = 0.5, "pull" = 0, "slow" = 0.0, "multi" = 0.0},
	"Rod2": {"zone" = 0.75, "pull" = 0, "slow" = 0.2, "multi" = 0.25},
	"Rod3": {"zone" = 1.0, "pull" = 1, "slow" = 0.4, "multi" = 0.5},
	"Rod4": {"zone" = 1.25, "pull" = 2, "slow" = 0.5, "multi" = 1.0},
}
const NO_ROD = {"zone" = 0.0, "pull" = 0, "slow" = 0.0, "multi" = 0.0}

# Sance v % podle hooku: [legendary, epic, rare], zbytek je common
const HOOK_CHANCES = {
	1: [0.1, 2.9, 17.0],   # zakladni Hook
	2: [1.0, 5.0, 30.0],   # Hook2
	3: [5.0, 15.0, 45.0],  # Hook3
	4: [15.0, 30.0, 40.0], # Hook4 (nejlepsi)
}

# Staty prutu (zone, pull, slow, multi)
func _rodStats(rod: Dictionary) -> Dictionary:
	# ostatni pruty (napr. testovaci na plazi) = zona podle rarity * 0.5
	return ROD_STATS.get(rod.get("name", ""), {"zone" = rod.get("rarity", 1) * 0.5, "pull" = 0, "slow" = 0.0, "multi" = 0.0})

# Jak dobry je prut (soucet statu) - pro automaticky vyber nejlepsiho prutu
func _rodScore(rod: Dictionary) -> float:
	var s = _rodStats(rod)
	return s["zone"] + s["pull"] + s["slow"] + s["multi"]

# Kolik ryb navic da prut pri jednom chyceni (0 nebo 1 podle sance "multi")
func _rodExtraFish(rod: Dictionary, rd: RandomNumberGenerator) -> int:
	return 1 if rd.randf() < _rodStats(rod)["multi"] else 0

# Sance [legendary, epic, rare] pro hook vcetne boostu rarity z akvarka
# (aq = false -> bez boostu z akvarka). Soucet nikdy nepresahne 100 %.
func _hookChances(hook: Dictionary, aq: bool = true) -> Array:
	var mult = (1.0 + _aqBoost("rarity")) if aq else 1.0
	var c = []
	for x in HOOK_CHANCES[clampi(hook.get("rarity", 1), 1, 4)]:
		c.append(x * mult)
	var total = c[0] + c[1] + c[2]
	if total > 100.0:
		for i in c.size():
			c[i] *= 100.0 / total
	return c


# ===========================================================================
# 7. Texty do info oken

# Cislo jako text procent (12.0 -> "12%", 12.5 -> "12.5%")
func _pct(x: float) -> String:
	return ("%.1f" % x).trim_suffix(".0") + "%"

# Radky se staty prutu (s = _rodStats)
func _rodLines(s: Dictionary) -> Array:
	return [
		"Zone: " + _pct(s["zone"] * 100.0),
		"Pull: -" + str(s["pull"]),
		"Accel: -" + _pct(s["slow"] * 100.0),
		"Multi catch: " + _pct(s["multi"] * 100.0),
	]

# Radky se sancemi hooku (c = _hookChances)
func _hookLines(c: Array) -> Array:
	return ["Legendary: " + _pct(c[0]), "Epic: " + _pct(c[1]), "Rare: " + _pct(c[2])]

# Text info okna slotu: typ, rarita, (modifier), level a staty
func _itemInfoText(item: Dictionary, withMod: bool = false) -> String:
	var t = "Type: " + _getType(item) + "\nRarity: " + _getRarity(item)
	if withMod and item["type"] == Items.Type.FISH:
		t += "\nModifier: " + item.get("mod", "Normal")
	return t + "\nLevel: " + str(item["rarity"]) + _statsText(item)

# Staty itemu do info okna (prut / hook / bait / mrkev), zacina "\n".
# Bez boostu z akvarka - ten je zapocitany az v panelu statu vpravo v inventari.
func _statsText(item: Dictionary) -> String:
	var lines = []
	match item.get("type", -1):
		Items.Type.ROD:
			lines = _rodLines(_rodStats(item))
		Items.Type.HOOK:
			lines = _hookLines(_hookChances(item, false))
		Items.Type.BAIT:
			lines = ["Mod luck: " + _pct(_baitModChance(item, false))]
		Items.Type.QUEST:
			if item.get("name", "") == Items.CARROT["name"]:
				lines = ["Double fish: " + _pct(CARROT_DOUBLE_CHANCE * 100.0), "Fish price: x" + str(CARROT_PRICE_MULT)]
	return "" if lines.is_empty() else "\n" + "\n".join(lines)

# Celkove staty hrace do panelu vpravo v inventari: jen vysledne hodnoty
# (vybaveny prut + hook + bait + boosty z akvarka + mrkev snehulaka dohromady)
func _playerStatsText() -> String:
	var rod = _getRod()
	var priceMult = (1.0 + _aqBoost("price")) * _carrotPriceMult()
	var lines = _rodLines(_rodStats(rod) if rod.has("name") else NO_ROD)
	lines += _hookLines(_hookChances(_getHook()))
	lines += [
		"Mod luck: " + _pct(_baitModChance(_getBait())),
		"Fish price: +" + _pct((priceMult - 1.0) * 100.0),
		"Extra fish: +" + str(_extraFish()),
	]
	if _hasCarrot():
		lines.append("Double fish: " + _pct(CARROT_DOUBLE_CHANCE * 100.0))
	return "\n".join(lines)

# Text boostu jedne ryby v akvarku (do info okna) - kazdy boost na svem radku:
# "Rarity: +10%" = celkem za tuhle rybu, pod tim kolik da jeden level
func _boostText(b: Dictionary) -> String:
	# $ k cene teto ryby (ma ho kazda ryba)
	var lines = ["Own price: +" + str(b["boost"]) + "$\n (+" + str(_ownPrice(b)) + "$/lvl)"]
	for kind in b.get("kinds", []):
		var per = _perLevel(kind, b.get("rarity", 1))
		if kind == "extra":
			lines.append(BOOST_LABEL[kind] + ": +" + str(int(per * b["level"])) + "\n (+" + str(int(per)) + "/lvl)")
		else:
			lines.append(BOOST_LABEL[kind] + ": +" + _pct(per * b["level"] * 100.0) + "\n (+" + _pct(per * 100.0) + "/lvl)")
	return "\n".join(lines)

# Text typu itemu do info okna
func _getType(item: Dictionary) -> String:
	if item.get("name", "") == Items.CARROT["name"]:
		return "Special Item"
	var t = item["type"]
	return Items.TYPE_NAMES[t] if t >= 0 and t < Items.TYPE_NAMES.size() else "?"

# Text rarity itemu do info okna
func _getRarity(item: Dictionary) -> String:
	var r = item["rarity"]
	return Items.RARITY_NAMES[r] if r >= 0 and r < Items.RARITY_NAMES.size() else "?"
