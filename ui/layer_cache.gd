extends Control
## Caches a rarely-changing 2D layer into a transparent SubViewport rendered
## with UPDATE_ONCE and displays it as a single premultiplied-alpha quad.

var viewport: SubViewport
var canvas: Control
var max_dim := 2048
var _view: TextureRect
var _last_phys := Vector2i.ZERO
var _last_logical := Vector2i.ZERO
var _enabled := false


static var _premult_mat: CanvasItemMaterial


static func _material() -> CanvasItemMaterial:
	if _premult_mat == null:
		_premult_mat = CanvasItemMaterial.new()
		_premult_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	return _premult_mat


func _init(draw_cb: Callable, dim := 2048) -> void:
	max_dim = dim
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_enabled = DisplayServer.get_name() != "headless"
	if not _enabled:
		return
	viewport = SubViewport.new()
	viewport.disable_3d = true
	viewport.transparent_bg = true
	viewport.gui_disable_input = true
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	add_child(viewport)
	canvas = Control.new()
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.draw.connect(draw_cb)
	viewport.add_child(canvas)
	_view = TextureRect.new()
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_view.stretch_mode = TextureRect.STRETCH_SCALE
	_view.texture = viewport.get_texture()
	_view.material = _material()
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_view)


func is_active() -> bool:
	return _enabled and viewport != null


func set_shown(on: bool) -> void:
	if _view and _view.visible != on:
		_view.visible = on


## Syncs physical & logical dimensions to the parent viewport. Returns true if
## the viewport size changed (meaning a redraw is required).
func sync_size(logical: Vector2) -> bool:
	if not is_active(): return false
	var vp := get_viewport()
	if vp == null: return false
	var vis_size := vp.get_visible_rect().size
	if vis_size.x <= 0.0 or vis_size.y <= 0.0 or logical.x <= 0.0 or logical.y <= 0.0:
		return false
	var scale_xy := Vector2(vp.size) / vis_size
	var phys_f := logical * scale_xy
	var peak := maxf(phys_f.x, phys_f.y)
	if peak > float(max_dim):
		phys_f *= float(max_dim) / peak
	var phys := Vector2i(maxi(1, roundi(phys_f.x)), maxi(1, roundi(phys_f.y)))
	var log_i := Vector2i(maxi(1, roundi(logical.x)), maxi(1, roundi(logical.y)))
	if phys == _last_phys and log_i == _last_logical:
		return false
	_last_phys = phys
	_last_logical = log_i
	viewport.size = phys
	viewport.size_2d_override = log_i
	viewport.size_2d_override_stretch = true
	canvas.size = logical
	return true


## Marks the cached texture dirty so the SubViewport re-renders once on the next draw.
func mark_dirty(logical: Vector2) -> void:
	if not is_active() or not is_visible_in_tree(): return
	sync_size(logical)
	if _view and not _view.visible: _view.visible = true
	canvas.queue_redraw()
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
