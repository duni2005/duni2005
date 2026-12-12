class_name CardWave
extends RefCounted
## One shared, always-running SubViewport that renders the rising-wave pattern
## (card_wave_mask.gdshader). Cards drawn by static code (strategy cards) map it onto their face:
## the texture animates by itself, so a card never has to be redrawn for it to move.
const SHADER = preload("res://assets/vfx/card_wave_mask.gdshader")
static var _viewport: SubViewport

static func texture() -> Texture2D:
	if _viewport == null:
		var tree := Engine.get_main_loop() as SceneTree
		if tree == null or tree.root == null:return null
		_viewport = SubViewport.new();_viewport.size = Vector2i(192, 128);_viewport.transparent_bg = true
		_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		var rect := ColorRect.new();rect.size = Vector2(192, 128);var m := ShaderMaterial.new();m.shader = SHADER;rect.material = m
		_viewport.add_child(rect);tree.root.add_child.call_deferred(_viewport)
	return _viewport.get_texture()
