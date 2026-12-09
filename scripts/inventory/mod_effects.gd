class_name ModEffects
extends RefCounted

# Efekty modifieru na ikone ryby v inventari:
#   Shiny = bile jiskry, Golden = zlata ikona + zlate jiskry,
#   Fire = plaminky, Frozen = padajici vlocky.
# Pouziti: ModEffects._apply(ikona, item) - vola ho UiHelpers._applyIconScale.

const FX_SHEET = "res://assets/sprites/effects/particles.png"
const GOLD_SHADER = "res://scripts/inventory/gold.gdshader"
# Vyrezy ze spritu particles.png
const FX_SPARKS = [Rect2(0, 1, 6, 5), Rect2(21, 6, 4, 4), Rect2(6, 13, 4, 4)]
const FX_FLAMES = [Rect2(3, 25, 5, 6), Rect2(22, 27, 3, 6), Rect2(13, 37, 3, 5)]
const WITH_FX = ["Shiny", "Fire", "Frozen", "Golden"]

# vytvori se jen jednou a pak se sdili mezi vsemi ikonami
static var _flakeTex: Texture2D
static var _goldMat: ShaderMaterial

# Prida / odebere efekt podle modifieru ryby (ikona = vis)
static func _apply(vis: Control, item: Dictionary) -> void:
	var isFish = item.get("type", -1) == Items.Type.FISH and item.get("name", "Empty") != "Empty"
	var mod = item.get("mod", "Normal") if isFish else "Normal"
	_applyGold(vis, mod == "Golden")
	var old = vis.get_node_or_null("ModFX")
	if old:
		if old.get_meta("mod", "") == mod:
			return   # efekt uz tam je
		vis.remove_child(old)
		old.queue_free()
	if not mod in WITH_FX:
		return
	var fx = Node2D.new()
	fx.name = "ModFX"
	fx.set_meta("mod", mod)
	fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sz = vis.size if vis.size != Vector2.ZERO else Vector2(64, 64)
	fx.position = sz / 2
	vis.add_child(fx)
	match mod:
		"Shiny":
			_addSparks(fx, sz, Color.WHITE)
		"Golden":
			_addSparks(fx, sz, Color(1.0, 0.85, 0.2))
		"Fire":
			_addFlames(fx, sz)
		"Frozen":
			_addSnow(fx, sz)

# Golden = ikona prebarvena do zlata (shader jen na ikone, jiskry ne)
static func _applyGold(vis: Control, on: bool) -> void:
	if on:
		if _goldMat == null:
			_goldMat = ShaderMaterial.new()
			_goldMat.shader = load(GOLD_SHADER)
		vis.material = _goldMat
	elif vis.material == _goldMat:
		vis.material = null

# Jiskry, ktere se objevi a zase zmizi (Shiny bile, Golden zlate)
static func _addSparks(fx: Node2D, sz: Vector2, color: Color) -> void:
	for r in FX_SPARKS:
		var p = _makeEmitter(_atlas(r), sz * 0.42, 4, 1.0)
		p.gravity = Vector2.ZERO
		p.scale_amount_min = 1.5
		p.scale_amount_max = 2.5
		p.scale_amount_curve = _popCurve()
		p.color = color
		fx.add_child(p)

# Plaminky stoupajici nahoru
static func _addFlames(fx: Node2D, sz: Vector2) -> void:
	for r in FX_FLAMES:
		var p = _makeEmitter(_atlas(r), Vector2(sz.x * 0.35, sz.y * 0.25), 4, 0.9)
		p.position.y = sz.y * 0.1
		p.gravity = Vector2(0, -40)
		p.initial_velocity_min = 5
		p.initial_velocity_max = 15
		p.direction = Vector2.UP
		p.spread = 20
		p.scale_amount_min = 2.0
		p.scale_amount_max = 2.5
		p.scale_amount_curve = _shrinkCurve()
		fx.add_child(p)

# Vlocky padajici shora
static func _addSnow(fx: Node2D, sz: Vector2) -> void:
	var p = _makeEmitter(_getFlake(), Vector2(sz.x * 0.45, sz.y * 0.1), 10, 2.2)
	p.position.y = -sz.y * 0.4
	p.gravity = Vector2(0, 12)
	p.direction = Vector2.DOWN
	p.spread = 25
	p.initial_velocity_min = 4
	p.initial_velocity_max = 10
	p.scale_amount_min = 1.2
	p.scale_amount_max = 2.0
	p.color = Color(0.8, 0.93, 1.0)
	p.scale_amount_curve = _shrinkCurve()
	fx.add_child(p)

static func _makeEmitter(tex: Texture2D, extents: Vector2, count: int, life: float) -> CPUParticles2D:
	var p = CPUParticles2D.new()
	p.texture = tex
	p.amount = count
	p.lifetime = life
	p.preprocess = life
	p.local_coords = true
	p.randomness = 0.5
	p.lifetime_randomness = 0.3
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = extents
	p.initial_velocity_min = 0
	p.initial_velocity_max = 0
	return p

static func _atlas(r: Rect2) -> AtlasTexture:
	var a = AtlasTexture.new()
	a.atlas = load(FX_SHEET)
	a.region = r
	return a

# Vlocka 5x5 (krizek s teckami v rozich)
static func _getFlake() -> Texture2D:
	if _flakeTex == null:
		var img = Image.create(5, 5, false, Image.FORMAT_RGBA8)
		for v in [Vector2i(2,0), Vector2i(2,1), Vector2i(0,2), Vector2i(1,2), Vector2i(2,2), Vector2i(3,2), Vector2i(4,2), Vector2i(2,3), Vector2i(2,4), Vector2i(1,1), Vector2i(3,1), Vector2i(1,3), Vector2i(3,3)]:
			img.set_pixelv(v, Color.WHITE)
		_flakeTex = ImageTexture.create_from_image(img)
	return _flakeTex

# Jiskra se objevi a zase zmizi
static func _popCurve() -> Curve:
	var c = Curve.new()
	c.add_point(Vector2(0, 0))
	c.add_point(Vector2(0.5, 1))
	c.add_point(Vector2(1, 0))
	return c

# Postupne se zmensuje
static func _shrinkCurve() -> Curve:
	var c = Curve.new()
	c.add_point(Vector2(0, 1))
	c.add_point(Vector2(1, 0.2))
	return c
