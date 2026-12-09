class_name Items
extends RefCounted

# Vsechna data itemu na jednom miste (startovni inventar, obchod, ryby,
# quest itemy snehulaka a mrkev).
# Pouziva se jako Items.FISH, Items.Type.ROD...

# Typ itemu (cislo se uklada do savu, proto poradi nemenit)
# TYPE_NAMES a RARITY_NAMES = texty do info okna (index = type / rarity)
enum Type { MONEY, ROD, HOOK, BAIT, FISH, QUEST }
const TYPE_NAMES = ["Currency", "Rod", "Hook", "Bait", "Fish", "Quest Item"]
const RARITY_NAMES = ["Special", "Common", "Rare", "Epic", "Legendary"]

# Penize nejsou item v inventari (jsou v Inventory.money). Ikona mince se
# pouziva misto "$" u cen a penez. MONEY zustava jen kvuli starym savum,
# kde byly penize jako item (Inventory._loadMoney je z inventare vytahne).
const COIN = "res://assets/sprites/items/coinSprite.png"
const MONEY = {"name" = "Money", "ref" = COIN, "amount" = 0, "type" = Type.MONEY, "rarity" = 0, "price" = 0}

# Prazdny slot v okne inventare / akvarka
const EMPTY = {"name" = "Empty"}

# Kazdy item je slovnik: name, ref (obrazek), amount (pocet), type, rarity, price
# Inventar na zacatku nove hry
const START_INV = [
	{"name" = "Rod", "ref" = "res://assets/sprites/items/rods/rod1.png", "amount" = 1, "type" = Type.ROD, "rarity" = 1, "price" = 0},
	{"name" = "Hook", "ref" = "res://assets/sprites/items/hooks/hook1.png", "amount" = 1, "type" = Type.HOOK, "rarity" = 1, "price" = 0},
	{"name" = "Bread", "ref" = "res://assets/sprites/items/baits/bait1.png", "amount" = 1, "type" = Type.BAIT, "rarity" = 1, "price" = 0},
]

# Obchod (price = prodejni cena, buyprice = nakupni cena)
const SHOP_ITEMS = [
	{"name" = "Rod2", "ref" = "res://assets/sprites/items/rods/rod2.png", "amount" = 1, "type" = Type.ROD, "rarity" = 2, "price" = 50, "buyprice" = 60},
	{"name" = "Rod3", "ref" = "res://assets/sprites/items/rods/rod3.png", "amount" = 1, "type" = Type.ROD, "rarity" = 3, "price" = 160, "buyprice" = 200},
	{"name" = "Rod4", "ref" = "res://assets/sprites/items/rods/rod4.png", "amount" = 1, "type" = Type.ROD, "rarity" = 4, "price" = 400, "buyprice" = 500},
	{"name" = "Hook2", "ref" = "res://assets/sprites/items/hooks/hook2.png", "amount" = 1, "type" = Type.HOOK, "rarity" = 2, "price" = 20, "buyprice" = 25},
	{"name" = "Hook3", "ref" = "res://assets/sprites/items/hooks/hook3.png", "amount" = 1, "type" = Type.HOOK, "rarity" = 3, "price" = 80, "buyprice" = 100},
	{"name" = "Hook4", "ref" = "res://assets/sprites/items/hooks/hook4.png", "amount" = 1, "type" = Type.HOOK, "rarity" = 4, "price" = 280, "buyprice" = 350},
	{"name" = "Fish", "ref" = "res://assets/sprites/items/baits/bait2.png", "amount" = 1, "type" = Type.BAIT, "rarity" = 1, "price" = 80, "buyprice" = 100},
	{"name" = "Worm", "ref" = "res://assets/sprites/items/baits/bait3.png", "amount" = 1, "type" = Type.BAIT, "rarity" = 2, "price" = 200, "buyprice" = 250},
	{"name" = "Gold Worm", "ref" = "res://assets/sprites/items/baits/bait4.png", "amount" = 1, "type" = Type.BAIT, "rarity" = 3, "price" = 480, "buyprice" = 600},
]

# Ryby podle rarity: [common, rare, epic, legendary]. chance = vaha v ramci skupiny (v %).
const FISH = [
	[
		{"name" = "Cod", "ref" = "res://assets/sprites/items/fish/fish1.png", "rarity" = 1, "amount" = 1, "type" = Type.FISH, "price" = 5, "chance" = 27},
		{"name" = "Salmon", "ref" = "res://assets/sprites/items/fish/fish2.png", "rarity" = 1, "amount" = 1, "type" = Type.FISH, "price" = 7, "chance" = 20},
		{"name" = "Carp", "ref" = "res://assets/sprites/items/fish/fish3.png", "rarity" = 1, "amount" = 1, "type" = Type.FISH, "price" = 6, "chance" = 24},
		{"name" = "Angry Fish", "ref" = "res://assets/sprites/items/fish/fish7.png", "rarity" = 1, "amount" = 1, "type" = Type.FISH, "price" = 9, "chance" = 13},
		{"name" = "Catfish", "ref" = "res://assets/sprites/items/fish/fish13.png", "rarity" = 1, "amount" = 1, "type" = Type.FISH, "price" = 8, "chance" = 16},
	],
	[
		{"name" = "Nemo", "ref" = "res://assets/sprites/items/fish/fish4.png", "rarity" = 2, "amount" = 1, "type" = Type.FISH, "price" = 15, "chance" = 32},
		{"name" = "Purple Fish", "ref" = "res://assets/sprites/items/fish/fish6.png", "rarity" = 2, "amount" = 1, "type" = Type.FISH, "price" = 20, "chance" = 23},
		{"name" = "Blue Fish", "ref" = "res://assets/sprites/items/fish/fish8.png", "rarity" = 2, "amount" = 1, "type" = Type.FISH, "price" = 18, "chance" = 28},
		{"name" = "Pink Fish", "ref" = "res://assets/sprites/items/fish/fish9.png", "rarity" = 2, "amount" = 1, "type" = Type.FISH, "price" = 22, "chance" = 17},
	],
	[
		{"name" = "Long Snout Cod", "ref" = "res://assets/sprites/items/fish/fish5.png", "rarity" = 3, "amount" = 1, "type" = Type.FISH, "price" = 35, "chance" = 40},
		{"name" = "Red Hunter Fish", "ref" = "res://assets/sprites/items/fish/fish10.png", "rarity" = 3, "amount" = 1, "type" = Type.FISH, "price" = 40, "chance" = 35},
		{"name" = "Obsidian Fish", "ref" = "res://assets/sprites/items/fish/fish11.png", "rarity" = 3, "amount" = 1, "type" = Type.FISH, "price" = 45, "chance" = 25},
	],
	[
		{"name" = "King Fish", "ref" = "res://assets/sprites/items/fish/fish12.png", "rarity" = 4, "amount" = 1, "type" = Type.FISH, "price" = 100},
		{"name" = "Skeleton Fish", "ref" = "res://assets/sprites/items/fish/fish14.png", "rarity" = 4, "amount" = 1, "type" = Type.FISH, "price" = 100},
	],
]

# Quest itemy snehulaka - pri chytani muzou zabrat misto ryby (viz Quests.QUEST_ITEMS)
const SCARF = {"name" = "Scarf", "ref" = "res://assets/sprites/characters/npc/snowman/scarf.png", "amount" = 1, "type" = Type.QUEST, "rarity" = 3, "price" = 0}
const HAT = {"name" = "Hat", "ref" = "res://assets/sprites/characters/npc/snowman/hat.png", "amount" = 1, "type" = Type.QUEST, "rarity" = 3, "price" = 0}

# Mrkev snehulaka - specialni item v inventari (jen ukazka boostu, neda se prodat)
const CARROT = {"name" = "Carrot", "ref" = "res://assets/sprites/placeholders/items/Carrot.png", "amount" = 1, "type" = Type.QUEST, "rarity" = 0, "price" = 0}
