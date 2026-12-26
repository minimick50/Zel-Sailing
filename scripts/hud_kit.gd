extends RefCounted
## Drawing helpers for the on-screen display. Everything comes out of one
## picture (art/hud/atlas.png, painted by tools/make_hud_art.py at twice size),
## so panels and icons drawn one after another go to the card as one batch.

const Atlas = preload("res://scripts/hud_atlas.gd")
const TEX = preload("res://art/hud/atlas.png")
const BODY = preload("res://fonts/AlegreyaSans-Bold.ttf")
const PLAIN = preload("res://fonts/AlegreyaSans-Medium.ttf")
const CAPS = preload("res://fonts/AlegreyaSansSC-ExtraBold.ttf")
const TITLE = preload("res://fonts/PirataOne-Regular.ttf")

const BRASS := Color(0.86, 0.69, 0.38)
const GOLD := Color(1.0, 0.86, 0.52)
const PARCH := Color(0.96, 0.92, 0.82)
const DIM := Color(0.72, 0.67, 0.58)
const SEPIA := Color(0.29, 0.18, 0.10)
const FADED := Color(0.29, 0.18, 0.10, 0.62)

## Borders of the nine-slice pieces, in pixels of the picture.
const EDGE := {"plaque": 44, "card": 20, "row": 20, "inkrow": 20, "keycap": 22, "padcap": 30, "frame": 16}


## The big sheet is kept as the small picture it was saved as, and unpacked once.
static var parchment := _parchment()
static var under := Transform2D.IDENTITY


static func _parchment() -> ImageTexture:
	var img := Image.new()
	img.load_webp_from_buffer(FileAccess.get_file_as_bytes("res://art/hud/parchment.webp"))
	img.fix_alpha_edges()
	return ImageTexture.create_from_image(img)


static func icon(ci: CanvasItem, piece: String, center: Vector2, zoom := 1.0, tint := Color.WHITE, turn := 0.0) -> void:
	var src: Rect2 = Atlas.R[piece]
	var size := src.size * 0.5 * zoom
	if turn == 0.0:
		ci.draw_texture_rect_region(TEX, Rect2(center - size * 0.5, size), src, tint)
		return
	ci.draw_set_transform_matrix(under * Transform2D(turn, center))
	ci.draw_texture_rect_region(TEX, Rect2(-size * 0.5, size), src, tint)
	ci.draw_set_transform_matrix(under)


static func lay(ci: CanvasItem, at := Vector2.ZERO, zoom := 1.0) -> void:
	## Everything after this goes there, that size, till you say otherwise. (Setting it on the page yourself won't do: the
	## pieces with corners need it for themselves, and put it back to this.)
	under = Transform2D(0.0, Vector2.ONE * zoom, 0.0, at)
	ci.draw_set_transform_matrix(under)


static func rect(ci: CanvasItem, r: Rect2, tint: Color) -> void:
	## A flat rectangle from the same picture, so it does not break the batch.
	var src: Rect2 = Atlas.R["white"]
	ci.draw_texture_rect_region(TEX, r, src.grow(-4), tint)


static func bar(ci: CanvasItem, r: Rect2, tint: Color) -> void:
	var src: Rect2 = Atlas.R["fill"]
	ci.draw_texture_rect_region(TEX, r, src.grow_individual(-4, 0, -4, 0), tint)


static func panel(ci: CanvasItem, piece: String, r: Rect2, tint := Color.WHITE) -> void:
	var e: float = EDGE[piece]
	var tile := RenderingServer.NINE_PATCH_TILE if piece == "plaque" else RenderingServer.NINE_PATCH_STRETCH
	ci.draw_set_transform_matrix(under.scaled_local(Vector2(0.5, 0.5)))
	RenderingServer.canvas_item_add_nine_patch(ci.get_canvas_item(), Rect2(r.position * 2.0, r.size * 2.0), Atlas.R[piece], TEX.get_rid(),
		Vector2(e, e), Vector2(e, e), tile, tile, true, tint)
	ci.draw_set_transform_matrix(under)


static func strip(ci: CanvasItem, r: Rect2, tint := Color.WHITE) -> void:
	## The dark ribbon behind a line of text; it fades out past both ends.
	ci.draw_set_transform_matrix(under.scaled_local(Vector2(0.5, 0.5)))
	RenderingServer.canvas_item_add_nine_patch(ci.get_canvas_item(), Rect2(r.position * 2.0, r.size * 2.0), Atlas.R["strip"], TEX.get_rid(),
		Vector2(64, 10), Vector2(64, 10), RenderingServer.NINE_PATCH_STRETCH, RenderingServer.NINE_PATCH_STRETCH, true, tint)
	ci.draw_set_transform_matrix(under)


static func text(ci: CanvasItem, pos: Vector2, s: String, size: int, col := PARCH, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0, font: Font = BODY, outline := 0) -> void:
	## pos is the baseline. With a width, the text is aligned inside it.
	if outline > 0:
		ci.draw_string_outline(font, pos, s, align, width, size, outline, Color(0.04, 0.03, 0.02, 0.88 * col.a))
	ci.draw_string(font, pos, s, align, width, size, col)


static func width(s: String, size: int, font: Font = BODY) -> float:
	return font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


static func key_width(k: String) -> float:
	return maxf(27.0, width(k, 16, CAPS) + 16.0)


static func key(ci: CanvasItem, pos: Vector2, k: String, tint := Color.WHITE, pad := false) -> float:
	## A key cap with its top left at pos. Returns how wide it is.
	var w := key_width(k)
	panel(ci, "padcap" if pad else "keycap", Rect2(pos, Vector2(w, 27)), tint)
	return w


static func key_text(ci: CanvasItem, pos: Vector2, k: String, alpha := 1.0) -> void:
	text(ci, pos + Vector2(0, 18.5), k, 16, Color(0.20, 0.13, 0.08, alpha), HORIZONTAL_ALIGNMENT_CENTER, key_width(k), CAPS)


static func flags(ci: CanvasItem, mid: Vector2, danger: int, ready_: int, zoom := 1.0, alpha := 1.0) -> void:
	## A row of storm flags, one for each step of danger. Red ones are more than you're fitted out for.
	var gap := 19.0 * zoom
	var x := mid.x - (danger - 1) * gap * 0.5
	for i in danger:
		icon(ci, "dang_ok" if i < ready_ else "dang_red", Vector2(x + i * gap, mid.y), zoom, Color(1, 1, 1, alpha))
