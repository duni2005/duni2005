class_name ArenaUI
extends RefCounted
## Shared presentation vocabulary. No domain/RNG/state mutation.
## Design tokens. Three kinds of surface, never mixed up:
##   windows  - framed (2px rim, radius 16, deep shadow): dialogs, sheets, overlays;
##   cards    - flat (1px line, radius 12, no shadow): sections and lists inside a page;
##   buttons  - raised (rim + a darker lip underneath, radius 12) and sink when pressed.
const BACKGROUND=Color("0a0e18")
const PANEL=Color("131a2b")
const SURFACE=Color("1b2438")
const BORDER=Color("36446a")
const WINDOW_RIM=Color("4d5d92")
const CARD_LINE=Color("2b375a")
const TEXT=Color("eef1fa")
const DISABLED=Color("5a6585")
const SUCCESS=Color("7ee0a1")
const INFO=Color("7cc4ff")
## UI rules 2: the smallest touch target.
const TOUCH=48
const SECONDARY=Color("2e3c66")
const DANGER_FILL=Color("b04656")
const RADIUS_WINDOW=16
const RADIUS_BUTTON=12
const RADIUS_CARD=12
const LIP=4
const ACCENT=Color("ffb15c")
const GOLD=Color("ffd98c")
## Secondary text: dimmer than TEXT so the main line stands out (UI rules 3).
const MUTED=Color("8792b0")
const DANGER=Color("ff8088")
const HP=Color("86e3a4")
## 플레이어 HP (the wallet's number and bar, its heart icon "player_hp").
const PLAYER_HP=Color("ff5a72")
const EVENT_NAMES={&"hotSpring":"온천",&"supply":"보물상자",&"prediction":"전투 예측",&"tokenShop":"토큰 상점",&"blacksmith":"대장장이",&"mangoSapling":"망고나무 묘목",&"gambler":"도박꾼의 방",&"abandonedShop":"버려진 상점",&"mushroom":"버섯 동굴",&"witchHut":"마녀 오두막",&"altar":"제단",&"astrologer":"점성술사의 방",&"arena":"투기장",&"innerMirror":"내면의 거울",&"redContract":"붉은 계약서",&"cathedral":"성당"}
const STANCE_NAMES={&"normal":"기본",&"cautious":"신중함",&"rush":"저돌적",&"cover":"엄호"}
const STANCE_HELP={&"normal":"균형 잡힌 기본 전투 성향",&"cautious":"거리를 유지하며 적의 공격이 빠질 때를 노리고, 패링을 더 잘 씁니다.",&"rush":"적에게 다가가 빠르게 공격합니다. 패링 성공률은 낮아집니다.",&"cover":"아군을 엄호하는 위치를 선택합니다."}
## Game font: Bithumb Gothic Original (Korean and Latin); numbers use Barlow Condensed.
const BODY_FONT := "res://assets/ui/fonts/bithumb_gothic_original.ttf"
static var shared_theme: Theme
static var pip_on: StyleBoxFlat
static var pip_off: StyleBoxFlat
static var body_font: Font
static var title_font: Font
static var condensed_font: Font
static func heading_font() -> Font:
	if title_font==null:
		var f:=FontVariation.new();f.base_font=load(BODY_FONT);f.variation_embolden=.1;title_font=f
	return title_font
static func numbers_font() -> Font:
	# Tabular figures: counters and prices keep their width as they change.
	if condensed_font==null:
		var f:=FontVariation.new();f.base_font=load("res://assets/ui/fonts/BarlowCondensed-ExtraBold.ttf")
		f.opentype_features={TextServerManager.get_primary_interface().name_to_tag("tnum"):1};condensed_font=f
	return condensed_font
static func android_logical_size(physical: Vector2i,dpi: int) -> Vector2i:
	# Android reports physical window pixels; controls are authored in dp.
	# Keep the same logical touch area as Web CSS pixels at high density.
	var density: float=clampf(float(dpi)/160.0,1.0,4.0)
	return Vector2i(maxi(1,roundi(physical.x/density)),maxi(1,roundi(physical.y/density)))
static func fit_window(window: Window) -> Vector2i:
	# Web Window.size is the backing buffer (CSS size * devicePixelRatio).
	# Breakpoints and touch targets must use CSS pixels, while canvas_items keeps
	# the high-resolution buffer for sharp text and correct input transforms.
	var logical: Vector2i=window.size
	if OS.has_feature("web"):
		var css_w=JavaScriptBridge.eval("window.innerWidth");var css_h=JavaScriptBridge.eval("window.innerHeight")
		# A page whose CSP forbids eval returns null; derive CSS pixels from the buffer instead.
		if css_w==null or css_h==null:logical=Vector2i((Vector2(window.size)/maxf(1,DisplayServer.screen_get_scale())).round())
		else:logical=Vector2i(maxi(1,int(css_w)),maxi(1,int(css_h)))
		window.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		window.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
	elif OS.has_feature("android"):
		logical=android_logical_size(window.size,DisplayServer.screen_get_dpi())
		window.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		window.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
	if window.content_scale_size!=logical:window.content_scale_size=logical
	return logical
## The price chip's face (buy buttons, and the price drawn on a card): dark brown, gold rim;
## unaffordable: a muted, greyish red.
## Buy chip: gold prices dark brown with a gold rim; token ("gem") prices a dark violet-tinted
## face with a sky-blue rim. Unaffordable: muted greyish red.
static func price_chip(state: String="normal",currency: String="gold") -> ArenaFrame:
	# 마법 토큰: a deep violet chip with a bright violet rim.
	if currency=="magic_token":
		var m: StyleBoxFlat=raised(Color("2a2023") if state=="disabled" else Color("2c1a52"),"normal" if state=="disabled" else state)
		m.set_border_width_all(2);m.border_color=Color("6b4d52") if state=="disabled" else Color("b48cff") if state!="hover" else Color("d4bcff")
		return frame(m)
	var token: bool=currency=="gem"
	var s: StyleBoxFlat=raised(Color("2a2023") if state=="disabled" else Color("221d40") if token else Color("3a2712"),"normal" if state=="disabled" else state)
	s.set_border_width_all(2);s.border_color=Color("6b4d52") if state=="disabled" else (Color("6fc4ff") if state!="hover" else Color("a6dcff")) if token else Color("ffd56a") if state!="hover" else Color("ffe49a")
	return frame(s)
## Price text colour on a buy chip.
static func price_ink(currency: String) -> Color:return Color("b4e2ff") if currency=="gem" else Color("e6d8ff") if currency=="magic_token" else Color("ffe58a")
static func price_button(button: Button,label: String,currency: String,amount: int,font_size: int=17) -> void:
	# "(label) (icon) amount" on a dark brown raised chip with a bright gold rim and yellow text;
	# unaffordable (disabled): a muted, greyish red chip and rim with soft text.
	button.text="";button.icon=null;button.custom_minimum_size.x=maxf(button.custom_minimum_size.x,96 if label.is_empty() else 124)
	# The button's own (empty) text line must not set its height; the row below draws the price.
	button.add_theme_font_size_override("font_size",8)
	var ink: Color=price_ink(currency)
	style_button(button,Color("221d40") if currency=="gem" else Color("2c1a52") if currency=="magic_token" else Color("3a2712"),ink)
	for state in ["normal","hover","pressed","hover_pressed","disabled"]:button.add_theme_stylebox_override(state,price_chip(state,currency))
	var row:=HBoxContainer.new();row.name="PriceRow";row.alignment=BoxContainer.ALIGNMENT_CENTER;row.mouse_filter=Control.MOUSE_FILTER_IGNORE;row.add_theme_constant_override("separation",6);row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);row.offset_bottom=-(LIP+1);button.add_child(row)
	# An empty label (buying, recruiting) shows the price alone.
	var text:=Label.new();text.text=label;text.visible=not label.is_empty();text.mouse_filter=Control.MOUSE_FILTER_IGNORE;row.add_child(text)
	var icon:=TextureRect.new();icon.texture=ArenaIcon.texture(currency);icon.custom_minimum_size=Vector2(16,16);icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;icon.mouse_filter=Control.MOUSE_FILTER_IGNORE;row.add_child(icon)
	var value:=Label.new();value.text=grouped(amount);value.add_theme_font_override("font",numbers_font());value.add_theme_font_size_override("font_size",font_size);value.add_theme_color_override("font_color",ink);value.mouse_filter=Control.MOUSE_FILTER_IGNORE;row.add_child(value)
	text.add_theme_color_override("font_color",ink)
	# Short of the price: red text (also when disabled later), and a tap says why.
	var paint:=func():
		for l in [value,text]:
			if is_instance_valid(l):l.add_theme_color_override("font_color",Color("bf9a9c") if button.disabled else ink)
	if button.has_meta("price_paint") and button.draw.is_connected(button.get_meta("price_paint")):button.draw.disconnect(button.get_meta("price_paint"))
	button.set_meta("price_paint",paint);paint.call();button.draw.connect(paint)
	why(button,{"gold":"골드가 부족합니다","gem":"토큰이 부족합니다","magic_token":"마법 토큰이 부족합니다"}.get(currency,""))
## The reason a disabled button shows (as a toast) when tapped.
static func why(button: BaseButton,reason: String) -> void:button.set_meta("why",reason)
## Accent rim gradient: the rim's colour at the bottom, shifted to a darker partner of its hue
## (gold to brown, purple to red, grey to a little blue).
static func rim_shade(c: Color) -> Color:
	if c.s<.2:return Color(c.lerp(Color("5f86c9"),.5).darkened(.15),c.a)
	# Blue to purple lean further round (purple to red); reds, golds and greens only step back a
	# little (gold to brown, red stays red).
	var shift: float=.13 if c.h>.55 and c.h<.9 else -.04
	return Color(Color.from_hsv(fposmod(c.h+shift,1.0),minf(1,c.s*1.1),c.v*.68),c.a)
## 라인배경: a dark rounded band behind a row (a name and its level), fading out to the right.
static func line_band(canvas: CanvasItem,rect: Rect2,alpha: float=.5,radius: float=10) -> void:
	var r: float=minf(radius,rect.size.y*.5);var points:=PackedVector2Array();var colors:=PackedColorArray()
	var corners: Array=[[Vector2(rect.position.x+r,rect.position.y+r),PI],[Vector2(rect.end.x-r,rect.position.y+r),PI*1.5],[Vector2(rect.end.x-r,rect.end.y-r),0.0],[Vector2(rect.position.x+r,rect.end.y-r),PI*.5]]
	for c in corners:
		for i in range(7):
			var p: Vector2=c[0]+Vector2.from_angle(c[1]+PI*.5*i/6.0)*r
			# A band exactly 2r tall makes neighbouring corners meet: a repeated point drops the polygon.
			if not points.is_empty() and (p.distance_to(points[-1])<.05 or p.distance_to(points[0])<.05):continue
			points.append(p)
			colors.append(Color(0,0,0,alpha*clampf(1-(p.x-rect.position.x)/maxf(1,rect.size.x),0,1)))
	canvas.draw_polygon(points,colors)
## 라인배경 behind a Label (drawn under its text, as wide as the label, a little past its left).
static func line_band_behind(label: Control) -> void:
	var band:=Control.new();band.name="LineBand";band.mouse_filter=Control.MOUSE_FILTER_IGNORE;band.show_behind_parent=true
	band.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);band.offset_left=-8;band.offset_top=-3;band.offset_bottom=3;label.add_child(band)
	band.draw.connect(func():line_band(band,Rect2(Vector2.ZERO,band.size),.6))
## The rounded border of `rect` (`width` wide, inside the rect) as a closed polyline coloured from
## `top` down to `rim_shade(top)`.
static func rim_line(rect: Rect2,radius: float,width: float,top: Color,bottom: Color=Color(0,0,0,0)) -> Array:
	if bottom.a<=0:bottom=rim_shade(top)
	var r: Rect2=rect.grow(-width*.5);var points:=PackedVector2Array();var colors:=PackedColorArray()
	# A point every ~4px, so a large window's round corners stay round (72 points cut them flat).
	var steps: int=clampi(int((r.size.x+r.size.y)*2/4.0),72,600)
	for i in range(steps+1):
		var p: Vector2=Motion.perimeter_point(r,maxf(0,radius-width*.5),float(i)/steps);points.append(p)
		colors.append(top.lerp(bottom,clampf((p.y-r.position.y)/maxf(1,r.size.y),0,1)))
	return [points,colors]
## Rounded gauge: a pill track with the fill inside it (never wider than the track). `edge` > 0
## draws a dark rim that much outside the track.
static func bar(canvas: CanvasItem,rect: Rect2,ratio: float,color: Color,track: Color=Color("0e1424"),edge: float=0) -> void:
	var box:=StyleBoxFlat.new();box.set_corner_radius_all(int(ceilf(rect.size.y*.5+edge)));box.anti_aliasing_size=.6
	if edge>0:box.bg_color=Color(0,0,0,.85);canvas.draw_style_box(box,rect.grow(edge))
	# The track is drawn with the same pill as the fill, so the empty and the full part are
	# exactly the same thickness.
	gradient_pill(canvas,rect,track,track)
	if ratio<=0:return
	gradient_pill(canvas,Rect2(rect.position,Vector2(minf(rect.size.x,maxf(rect.size.y,rect.size.x*ratio)),rect.size.y)),color,bar_shade(color))
## A bar fill's partner colour at its right end: the hue leans a little toward gold (red to
## orange, green to yellow, blue to cyan, purple to pink) and lightens.
static func bar_shade(c: Color) -> Color:
	if c.s<.15:return c.lightened(.15)
	var d: float=fposmod(.12-c.h+.5,1.0)-.5
	return Color(Color.from_hsv(fposmod(c.h+clampf(d,-.11,.11),1.0),minf(1,c.s*1.15),minf(1,c.v*1.08)),c.a)
## A rounded (pill) shape filled with a left-to-right gradient, edges smoothed.
static func gradient_pill(canvas: CanvasItem,rect: Rect2,left: Color,right: Color) -> void:
	if rect.size.x<1 or rect.size.y<1:return
	var points:=PackedVector2Array();var colors:=PackedColorArray()
	var r: float=minf(rect.size.y,rect.size.x)*.5;var mid_y: float=rect.position.y+rect.size.y*.5
	# Right end (top to bottom), then the left end (bottom to top): half circles of radius r.
	for side in [[rect.end.x-r,-PI*.5],[rect.position.x+r,PI*.5]]:
		for i in range(9):
			var p: Vector2=Vector2(side[0],mid_y)+Vector2.from_angle(side[1]+PI*i/8.0)*Vector2(r,rect.size.y*.5);points.append(p)
			colors.append(left.lerp(right,clampf((p.x-rect.position.x)/rect.size.x,0,1)))
	canvas.draw_polygon(points,colors)
	points.append(points[0]);colors.append(colors[0]);canvas.draw_polyline_colors(points,colors,1.0,true)
static func tab(button: Button) -> void:
	# Segmented tabs: dark faces in a row; the selected one is only a step lighter with bright
	# text (no coloured rim, no glow), so the tabs never outshine the screen's buttons.
	for state in ["normal","hover","pressed","hover_pressed","disabled"]:
		var on: bool=state in ["pressed","hover_pressed"]
		var style: StyleBoxFlat=box(Color("2a3656") if on else Color("111829") if state!="hover" or touch_ui() else Color("161e33"),Color.TRANSPARENT)
		style.set_corner_radius_all(RADIUS_BUTTON);style.content_margin_top=7;style.content_margin_bottom=7;style.set_border_width_all(0)
		button.add_theme_stylebox_override(state,frame(style,0))
	button.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	for name in ["font_pressed_color","font_hover_pressed_color"]:button.add_theme_color_override(name,Color("ffffff"))
	for name in ["font_color","font_hover_color","font_focus_color"]:button.add_theme_color_override(name,Color("7f8aa8"))
## Kind filter (전체 · 액티브 · 패시브, item grades …): a small, quiet pill. Unselected: no face,
## muted text; selected: a soft steel face and bright text, no rim or glow (less than a tab).
static func filter(button: Button) -> void:
	for state in ["normal","hover","pressed","hover_pressed","disabled"]:
		var on: bool=state in ["pressed","hover_pressed"]
		var s: StyleBoxFlat=box(Color("26324f") if on else Color(0,0,0,0),Color.TRANSPARENT);s.set_border_width_all(0);s.set_corner_radius_all(16)
		s.content_margin_left=10;s.content_margin_right=10;s.content_margin_top=4;s.content_margin_bottom=4
		button.add_theme_stylebox_override(state,s)
	button.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	for name in ["font_pressed_color","font_hover_pressed_color"]:button.add_theme_color_override(name,TEXT)
	for name in ["font_color","font_hover_color","font_focus_color"]:button.add_theme_color_override(name,Color(MUTED,.8))
	button.add_theme_font_size_override("font_size",12)
static func quiet(button: Button,selected: bool=false) -> void:
	# Low-priority controls: a small dark raised face; selection turns it steel blue.
	style_button(button,Color("3a4d86") if selected else Color("1a2338"),TEXT if selected else Color("b4c2e0"))
static func page_rect(node: Node) -> Rect2i:
	# Full-page dialogs open at their final rect, so they never jump after the first frames.
	var root: Window=node.get_tree().root
	return Rect2i(Vector2i.ZERO,root.content_scale_size if root.content_scale_size!=Vector2i.ZERO else root.size)
static func touch_ui() -> bool:
	return DisplayServer.is_touchscreen_available()
static func is_held(button: BaseButton) -> bool:
	# Finger (or mouse) is down on the button right now, and the gesture has not become a scroll.
	if button.disabled or button.get_meta("drag_canceled",false):return false
	var mode: int=button.get_draw_mode()
	return (mode==BaseButton.DRAW_PRESSED or mode==BaseButton.DRAW_HOVER_PRESSED) and not (button.toggle_mode and button.button_pressed)
static func pip_style(on: bool) -> StyleBoxFlat:
	if pip_on==null:pip_on=box(GOLD,GOLD);pip_off=box(Color("26304a"),Color("26304a"));pip_on.set_corner_radius_all(1);pip_off.set_corner_radius_all(1)
	return pip_on if on else pip_off
## A raised button face: a flat `base` fill, a lighter rim and a darker lip underneath. Pressed, the face sinks onto its lip;
## disabled, it goes flat and dim.
static func raised(base: Color,state: String="normal") -> StyleBoxFlat:
	var s:=StyleBoxFlat.new();s.set_corner_radius_all(RADIUS_BUTTON)
	s.content_margin_left=10;s.content_margin_right=10;s.content_margin_top=8;s.content_margin_bottom=8
	var face: Color=base.lightened(.08) if state=="hover" else base.darkened(.1) if state in ["pressed","hover_pressed"] else base
	# Disabled: one neutral dark slate for every kind of button.
	if state=="disabled":face=Color("1f2638")
	# No light rim: the dark outline (ArenaFrame) frames the face.
	s.bg_color=face;s.set_border_width_all(0);s.border_color=face
	# The lip is a hard 1px-soft shadow straight below (Godot skips a shadow of size 0).
	s.shadow_color=base.darkened(.6) if state!="disabled" else Color("0e1320");s.shadow_size=1
	var lip: int=1 if state in ["pressed","hover_pressed"] else 2 if state=="disabled" else LIP
	s.shadow_offset=Vector2(0,lip);s.expand_margin_bottom=0
	# Sinking: the face moves down by the lip it loses, the text with it.
	if state in ["pressed","hover_pressed"]:s.expand_margin_top=-(LIP-1);s.expand_margin_bottom=LIP-1;s.content_margin_top+=LIP-1;s.content_margin_bottom-=LIP-1
	return s
## Applies a raised style for every state, with matching text colours.
static func style_button(button: Button,base: Color,text: Color=TEXT) -> void:
	for state in ["normal","hover","pressed","hover_pressed","disabled"]:button.add_theme_stylebox_override(state,frame(raised(base,state if state!="hover" or not touch_ui() else "normal")))
	button.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	for name in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:button.add_theme_color_override(name,text)
	button.add_theme_color_override("font_disabled_color",Color(MUTED,.55))
	for name in ["icon_normal_color","icon_hover_color","icon_pressed_color","icon_focus_color","icon_hover_pressed_color"]:button.add_theme_color_override(name,Color.WHITE)
	button.add_theme_color_override("icon_disabled_color",Color(1,1,1,.4))
## Main action: a solid warm orange, dark text.
static func primary(button: Button) -> void:
	button.set_meta("primary_cta",true);style_button(button,Color("ffa24a"),Color("2a1405"))
	# A light streak crosses it every few seconds (UiMotion.breathe; also for buttons styled late).
	if button.is_inside_tree():UiMotion.breathe.call_deferred(button)
## Everyday action: steel blue (also the theme default).
static func secondary(button: Button) -> void:style_button(button,SECONDARY)
## Irreversible action: a dark face with a red rim and red text (it always asks first).
static func danger(button: Button) -> void:
	style_button(button,Color("3a1a24"),Color("ffb3b8"))
	for state in ["normal","hover","pressed","hover_pressed"]:
		var s: StyleBoxFlat=raised(Color("3a1a24"),state);s.border_color=DANGER;s.set_border_width_all(2);button.add_theme_stylebox_override(state,frame(s))
## The v2 surface round a flat style: dark outline, faint top light, inner line, top highlight.
static func frame(flat: StyleBoxFlat,strength: float=1.0) -> ArenaFrame:return ArenaFrame.wrap(flat,strength)
static func button_box(color: Color,border: Color) -> StyleBoxFlat:
	var s: StyleBoxFlat=box(color,border);return s
## Framed window surface (dialogs, sheets, overlays).
static func window_style(rim: Color=WINDOW_RIM,fill: Color=PANEL) -> StyleBoxFlat:
	# The plain window has no light rim (the dark outline frames it); a tinted rim (victory gold…) stays.
	var s:=box(fill,rim);s.set_border_width_all(0 if rim==WINDOW_RIM else 2);s.set_corner_radius_all(RADIUS_WINDOW)
	s.shadow_color=Color(0,0,0,.55);s.shadow_size=22;s.shadow_offset=Vector2(0,8)
	for side in ["left","right","top","bottom"]:s.set("content_margin_"+side,16)
	return s
## Flat card surface (sections inside a page or window). A given line is a soft 2px rim; a blue or
## violet line turns a quiet slate (no purple cast, not bright). Wrap it in `frame` for the rim's
## gradient and the face's shade.
static func card_style(line: Color=CARD_LINE,fill: Color=SURFACE) -> StyleBoxFlat:
	var rim: Color=line
	if line!=CARD_LINE and line.h>.5 and line.h<.85:rim=Color(Color.from_hsv(.6,minf(line.s,.26),line.v*.82),line.a)
	var s:=box(fill,rim);s.set_corner_radius_all(RADIUS_CARD);s.set_border_width_all(0 if line==CARD_LINE else 2)
	for side in ["left","right"]:s.set("content_margin_"+side,12)
	for side in ["top","bottom"]:s.set("content_margin_"+side,10)
	return s
static func box(color: Color,border: Color=Color("36446a")) -> StyleBoxFlat:
	var s:=StyleBoxFlat.new();s.bg_color=color;s.border_color=border
	s.set_border_width_all(1);s.set_corner_radius_all(7)
	s.content_margin_left=8;s.content_margin_right=8;s.content_margin_top=5;s.content_margin_bottom=5
	return s
static func get_theme() -> Theme:
	if shared_theme!=null:return shared_theme
	shared_theme=Theme.new();shared_theme.default_font_size=14
	body_font=load(BODY_FONT);shared_theme.default_font=body_font
	# Cards: flat. Windows (dialogs) and their embedded frames: framed with a deep shadow.
	shared_theme.set_stylebox("panel","PanelContainer",frame(card_style(),.7))
	# A dialog's panel fills its own window, so a shadow would only be clipped there.
	var dialog:=window_style();dialog.shadow_size=0
	for kind in ["AcceptDialog","ConfirmationDialog"]:shared_theme.set_stylebox("panel",kind,frame(dialog))
	var frame: StyleBoxFlat=window_style();frame.expand_margin_top=30
	for state in ["embedded_border","embedded_unfocused_border"]:shared_theme.set_stylebox(state,"Window",frame)
	shared_theme.set_color("title_color","Window",TEXT);shared_theme.set_font("title_font","Window",heading_font());shared_theme.set_font_size("title_font_size","Window",16);shared_theme.set_constant("title_height","Window",30)
	# Buttons: raised steel-blue faces by default.
	for state in ["normal","hover","pressed","hover_pressed","disabled"]:shared_theme.set_stylebox(state,"Button",frame(raised(SECONDARY,state if state!="hover" or not touch_ui() else "normal")))
	shared_theme.set_stylebox("focus","Button",StyleBoxEmpty.new() if touch_ui() else _focus_ring())
	shared_theme.set_type_variation("ArenaCard","Button")
	for state in ["normal","hover","pressed","hover_pressed","disabled","focus"]:shared_theme.set_stylebox(state,"ArenaCard",StyleBoxEmpty.new())
	# Native text is accessibility metadata; the authored card draws all visible type.
	shared_theme.set_font_size("font_size","ArenaCard",1)
	for state in ["font_color","font_hover_color","font_pressed_color","font_disabled_color","font_focus_color","font_hover_pressed_color"]:shared_theme.set_color(state,"ArenaCard",Color.TRANSPARENT)
	shared_theme.set_color("font_color","Label",TEXT)
	for name in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:shared_theme.set_color(name,"Button",TEXT)
	shared_theme.set_color("font_disabled_color","Button",Color(MUTED,.55))
	shared_theme.set_font_size("font_size","Button",14)
	# Option menus and toggles follow the button language; scroll bars are not drawn at all (lists
	# still scroll by drag and wheel).
	for state in ["normal","hover","pressed","disabled"]:shared_theme.set_stylebox(state,"OptionButton",frame(raised(SECONDARY,state if state!="hover" or not touch_ui() else "normal")))
	for state in ["normal","hover","pressed","hover_pressed","disabled"]:shared_theme.set_stylebox(state,"CheckButton",StyleBoxEmpty.new())
	for bar in ["VScrollBar","HScrollBar"]:
		for part in ["scroll","scroll_focus","grabber","grabber_highlight","grabber_pressed"]:shared_theme.set_stylebox(part,bar,StyleBoxEmpty.new())
	# Track and fill: same shape, no border on either, so the empty and the full part match in thickness.
	var bar_bg:=box(Color("0d1322"),Color.TRANSPARENT);bar_bg.set_border_width_all(0);bar_bg.set_corner_radius_all(6);var bar_fill:=box(ACCENT,Color.TRANSPARENT);bar_fill.set_border_width_all(0);bar_fill.set_corner_radius_all(6)
	shared_theme.set_stylebox("background","ProgressBar",bar_bg);shared_theme.set_stylebox("fill","ProgressBar",bar_fill)
	var tip:=window_style();tip.shadow_size=8;for side in ["left","right","top","bottom"]:tip.set("content_margin_"+side,8)
	shared_theme.set_stylebox("panel","TooltipPanel",tip)
	var line:=StyleBoxLine.new();line.color=Color("070b12",.55);line.thickness=1;shared_theme.set_stylebox("separator","HSeparator",line)
	ArenaControls.apply(shared_theme)
	shared_theme.set_constant("separation","VBoxContainer",8);shared_theme.set_constant("separation","HBoxContainer",8)
	shared_theme.set_constant("h_separation","HFlowContainer",8);shared_theme.set_constant("v_separation","HFlowContainer",6)
	return shared_theme
static func _focus_ring() -> StyleBoxFlat:
	var ring:=box(Color.TRANSPARENT,Color(ACCENT,.8));ring.draw_center=false;ring.set_border_width_all(2);ring.set_corner_radius_all(RADIUS_BUTTON+2);ring.expand_margin_left=2;ring.expand_margin_right=2;ring.expand_margin_top=2;ring.expand_margin_bottom=2
	return ring
static func install(root: Control) -> void:
	if root.is_inside_tree():root.get_window().title="DUNI ARENA"
	root.theme=get_theme()
	if root.get_node_or_null("PresentationBackground")==null:
		var bg:=AmbientBackdrop.new();bg.name="PresentationBackground";bg.color=BACKGROUND;bg.mouse_filter=Control.MOUSE_FILTER_IGNORE;bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);root.add_child(bg);root.move_child(bg,0)
static func safe_margin(margin: MarginContainer) -> void:
	for side in ["left","right","top","bottom"]:margin.add_theme_constant_override("margin_"+side,10 if side in ["top","bottom"] else 8)
	if DisplayServer.get_name()!="headless":
		var safe: Rect2i=DisplayServer.get_display_safe_area()
		# Full-page dialogs are embedded subwindows; the device insets belong to the app's root window.
		var window: Window=margin.get_tree().root if margin.is_inside_tree() else margin.get_window()
		if safe.size.x>0 and window.mode==Window.MODE_FULLSCREEN:
			var scale: Vector2=Vector2(window.content_scale_size)/Vector2(window.size)
			margin.add_theme_constant_override("margin_top",maxi(16,int((safe.position.y-window.position.y)*scale.y)))
			margin.add_theme_constant_override("margin_bottom",maxi(16,int((window.position.y+window.size.y-safe.end.y)*scale.y)))
## The device's bottom inset (navigation bar) in the game's units; 0 off a phone.
static func safe_bottom(node: Node) -> int:
	if DisplayServer.get_name()=="headless" or not node.is_inside_tree():return 0
	var safe: Rect2i=DisplayServer.get_display_safe_area();var window: Window=node.get_tree().root
	if safe.size.x<=0 or window.mode!=Window.MODE_FULLSCREEN:return 0
	return maxi(0,int((window.position.y+window.size.y-safe.end.y)*float(window.content_scale_size.y)/window.size.y))
static func number(value: float) -> String:
	return str(roundi(value)) if is_equal_approx(value,roundf(value)) else "%.1f"%value
static func grouped(value: int) -> String:
	var text: String=str(value);var out: String=""
	for i in range(text.length()):
		if i>0 and (text.length()-i)%3==0:out+=","
		out+=text[i]
	return out
static func hp(value: float,maximum: float) -> String:return "%d / %d"%[ceili(value),ceili(maximum)]
## 멀티 대전 numbers the second player's units from 500001; they show from #1 too.
static func member_label(id: String) -> String:return "#%d"%(int(id.trim_prefix("member_"))%500000)
static func stance(value: StringName) -> String:return STANCE_NAMES.get(value,String(value))
static func nav_button(kind: String,callback: Callable) -> ArenaCard:
	var button:=ArenaCard.new();button.card_type="nav";button.kind=kind
	button.text={"guild":"유닛 / 인벤토리","menu":"메뉴","close":"닫기"}.get(kind,kind)
	button.tooltip_text=button.text;button.custom_minimum_size=Vector2(TOUCH,TOUCH)
	bind(button,callback)
	if kind in ["close","menu"]:on_back(button)
	return button
## Android back: a visible `target` answers it, the last one in the tree first. A button is
## pressed; anything else runs `callback`.
static func on_back(target: Control,callback: Callable=Callable()) -> void:
	target.set_meta("on_back",callback);target.add_to_group(&"back_target")
## A one-line title that shrinks its font (largest down to smallest) until its text fits its width,
## again whenever it is resized; call it again after changing the text.
static func fit_label(label: Label,largest: int,smallest: int=12) -> void:
	label.set_meta("fit_sizes",[largest,smallest])
	if not label.has_meta("fit_hooked"):label.set_meta("fit_hooked",true);label.resized.connect(_refit.bind(label))
	_refit(label)
static func _refit(label: Label) -> void:
	var sizes: Array=label.get_meta("fit_sizes");var font: Font=label.get_theme_font("font");var size: int=sizes[0]
	if label.size.x>0:
		while size>sizes[1] and font.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>label.size.x:size-=1
	label.add_theme_font_size_override("font_size",size)
static func room_title(room: RoomState) -> String:
	var label: String=EVENT_NAMES.get(room.event_type,RoomType.LABELS[room.room_type])
	return "%d층 · %d번 방 · %s"%[room.floor_index+1,room.lane+1,label]
static func bind(button: Button,callback: Callable) -> void:
	button.custom_minimum_size.y=maxf(TOUCH,button.custom_minimum_size.y)
	button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	button.mouse_filter=Control.MOUSE_FILTER_PASS
	if not button.has_meta("tap_hooked"):
		button.set_meta("tap_hooked",true);button.set_meta("tap_origin",Vector2.ZERO);button.set_meta("drag_canceled",false)
		button.gui_input.connect(_button_input.bind(button))
		button.tree_entered.connect(func():_scroll_position(button,true))
	if button.is_inside_tree():_scroll_position(button,true)
	if button.has_meta("bound_action") and button.pressed.is_connected(button.get_meta("bound_action")):button.pressed.disconnect(button.get_meta("bound_action"))
	var action: Callable=func():
		# A real touch owns its gesture. Ignore the synthesized mouse release,
		# including the native Button's second toggle, without a timer/click delay.
		if not button.get_meta("touch_dispatch",false) and button.get_meta("touch_owned",false):
			if button.toggle_mode:button.set_pressed_no_signal(button.get_meta("touch_toggle",button.button_pressed));button.queue_redraw()
			return
		if button.get_meta("drag_canceled",false) or (not button.get_meta("touch_dispatch",false) and button.get_meta("action_frame",-1)==Engine.get_process_frames()):return
		button.set_meta("action_frame",Engine.get_process_frames());button.get_tree().root.set_meta("action_point",control_center(button))
		if OS.has_feature("mobile") and GameSettings.vibration:Input.vibrate_handheld(12)
		callback.call()
	button.set_meta("bound_action",action);button.pressed.connect(action)
static func _scroll_position(button: Control,tune: bool=false) -> Vector2:
	var result:=Vector2.ZERO;var parent: Node=button.get_parent()
	while parent!=null:
		if parent is ScrollContainer:
			if tune:parent.scroll_deadzone=maxi(18,parent.scroll_deadzone)
			result+=Vector2(parent.scroll_horizontal,parent.scroll_vertical)
		parent=parent.get_parent()
	return result
static func _button_input(event: InputEvent,button: Button) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if button.disabled or button.has_meta("touch_index"):return
			button.set_meta("touch_index",event.index);button.set_meta("tap_origin",event.position);button.set_meta("scroll_origin",_scroll_position(button));button.set_meta("drag_canceled",false);button.set_meta("touch_owned",true);button.set_meta("touch_initial",button.button_pressed);button.set_meta("touch_toggle",button.button_pressed)
		elif button.get_meta("touch_index",-1)==event.index:
			button.remove_meta("touch_index")
			var valid: bool=not event.canceled and not button.disabled and not button.get_meta("drag_canceled",false) and event.position.distance_to(button.get_meta("tap_origin"))<=18 and _scroll_position(button).distance_to(button.get_meta("scroll_origin"))<4 and Rect2(Vector2.ZERO,button.size).has_point(event.position)
			if valid:
				if button.toggle_mode:button.set_pressed_no_signal(not bool(button.get_meta("touch_initial")))
				button.set_meta("touch_toggle",button.button_pressed);button.set_meta("touch_dispatch",true);button.pressed.emit();button.set_meta("touch_dispatch",false);button.queue_redraw()
			else:button.set_meta("touch_toggle",button.button_pressed)
			button.accept_event()
	elif event is InputEventScreenDrag and button.get_meta("touch_index",-1)==event.index:
		if event.position.distance_to(button.get_meta("tap_origin"))>18:button.set_meta("drag_canceled",true);button.queue_redraw()
	elif event is InputEventMouseButton and event.device!=-1 and event.pressed:
		button.set_meta("touch_owned",false);button.set_meta("tap_origin",event.position);button.set_meta("drag_canceled",false)
	elif event is InputEventKey and event.pressed:button.set_meta("touch_owned",false);button.set_meta("drag_canceled",false)
	elif event is InputEventMouseMotion and event.device!=-1 and event.button_mask!=0:
		if event.position.distance_to(button.get_meta("tap_origin"))>18:button.set_meta("drag_canceled",true)
static func reason(code: String) -> String:
	return {"OUTSIDE_DEPLOYMENT_ZONE":"강조된 배치 영역 안을 선택하세요.","TOO_CLOSE":"다른 유닛과 최소 58만큼 거리를 두세요.","DEAD_MEMBER":"사망한 길드원은 배치할 수 없습니다.","ALREADY_DEPLOYED":"이미 배치된 길드원입니다. 위치를 옮길 수 있습니다.","SORTIE_FULL":"출정 인원이 가득 찼습니다. 강화 탭의 길드 확장에서 출정 가능 수를 늘릴 수 있습니다.","BOSS_LOCKED":"사냥 허가증을 낀 유닛은 챕터 보스 방에 출정할 수 없습니다.","TOWER_LOCKED":"감시자 시너지 단계만큼만 감시탑을 배치할 수 있습니다.","GUILD_FULL":"길드를 확장해 길드 인원을 늘리세요","INVALID_POSITION":"유효한 전장 위치를 선택하세요.","INSUFFICIENT_GOLD":"골드가 부족합니다.","INSUFFICIENT_TOKENS":"토큰이 부족합니다.","NO_EFFECT":"현재 대상에게 효과가 없습니다.","INVALID_TARGET":"살아 있는 아군을 선택하세요.","NOT_AVAILABLE":"이번 층에서 사용할 수 없습니다.","UNAVAILABLE":"사용 기록 또는 쿨타임 때문에 사용할 수 없습니다.","NOT_HOLD":"전투가 완전히 정지한 뒤 사용할 수 있습니다.","DUPLICATE":"이미 적용된 카드입니다.","NOT_PAUSED":"터닝포인트 정지 중에 사용할 수 있습니다.","NOT_IN_HAND":"가지고 들어온 카드가 아닙니다.","USED":"이번 전투에서 이미 사용했습니다.","COOLDOWN":"쿨타임 중입니다.","CONDITION":"조건에 맞는 대상이 아닙니다.","NO_POSITION":"놓을 수 없는 위치입니다."}.get(code,code.replace("_"," ").to_lower())

static func plain(value: String) -> String:
	var out: String=""
	for i in range(value.length()):
		var code: int=value.unicode_at(i)
		if code>=0x1F000 or code==0xFE0F or code==0x200D:continue
		out+=value[i]
	return out.strip_edges()

## The red 대가 line of an item (사냥 허가증 · 배수진의 인장 · 계약의 인장), hidden for others.
const COST_RED := Color("ff6b6b")
static func cost_label(parent: Node,kind: StringName,font_size: int=12,center: bool=false) -> Label:
	var l:=Label.new();l.name="CostLine";l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.add_theme_font_size_override("font_size",font_size);l.add_theme_color_override("font_color",COST_RED)
	if center:l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	l.text=ItemCatalog.cost_text(kind);l.visible=l.text!="";parent.add_child(l);return l
## Window title bar: title on the left, a round close button on the right, a hairline below.
static func dialog_header(window: AcceptDialog,column: VBoxContainer,title: String) -> Button:
	window.borderless=true;window.transparent_bg=true;window.get_ok_button().hide()
	var row:=HBoxContainer.new();column.add_child(row);column.move_child(row,0)
	var label:=Label.new();label.text=title;label.add_theme_font_override("font",heading_font());label.add_theme_font_size_override("font_size",19);label.size_flags_horizontal=Control.SIZE_EXPAND_FILL;label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;row.add_child(label)
	var close:=close_button(window.hide);row.add_child(close)
	var line:=HSeparator.new();column.add_child(line);column.move_child(line,1)
	return close
## Every yes/no question (UI rules 6-7): the same window as the other dialogs - title and close on
## top, the question in body type, then 취소 (secondary) and the answer (main, or red when it cannot
## be undone) side by side at touch height - over the dimmed page. A plain notice (AcceptDialog)
## gets the same window with its one button.
static func confirm(dialog: AcceptDialog,parent: Control,irreversible: bool=false) -> void:
	var question: String=dialog.dialog_text;dialog.dialog_text=""
	var column:=VBoxContainer.new();column.add_theme_constant_override("separation",12);dialog.add_child(column)
	dialog_header(dialog,column,dialog.title);dialog.get_ok_button().show()
	var text:=Label.new();text.text=question;text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;text.custom_minimum_size.x=280;text.add_theme_font_size_override("font_size",16);column.add_child(text)
	var ok: Button=dialog.get_ok_button();var buttons: Array=[ok]
	dialog.add_theme_constant_override("buttons_min_width",124);dialog.add_theme_constant_override("buttons_min_height",TOUCH);dialog.add_theme_constant_override("buttons_separation",12)
	if dialog is ConfirmationDialog:buttons.append(dialog.get_cancel_button());secondary(dialog.get_cancel_button())
	for b in buttons:b.custom_minimum_size=Vector2(124,TOUCH);b.add_theme_font_override("font",heading_font());b.add_theme_font_size_override("font_size",16)
	if irreversible:danger(ok)
	else:primary(ok)
	if parent!=null:ArenaModalBackdrop.new().connect_window(dialog,parent)
## "을" after a final consonant, else "를".
static func object_particle(word: String) -> String:
	var code: int=word.unicode_at(word.length()-1) if not word.is_empty() else 0
	return "을" if code>=0xAC00 and code<=0xD7A3 and (code-0xAC00)%28!=0 else "를"
## Asks before an irreversible action: `text` says what is lost; `ok` runs `callback`.
static func ask(parent: Node,title: String,text: String,ok: String,callback: Callable) -> void:
	var dialog:=ConfirmationDialog.new();dialog.title=title;dialog.dialog_text=text;dialog.ok_button_text=ok;dialog.cancel_button_text="취소"
	parent.add_child(dialog);confirm(dialog,parent if parent is Control else null,true)
	dialog.confirmed.connect(callback);dialog.visibility_changed.connect(func():if not dialog.visible:dialog.queue_free.call_deferred())
	dialog.popup_centered()
## Round close button, the same raised circle as the page close buttons.
static func close_button(callback: Callable) -> Button:
	var close:=nav_button("close",callback);close.tooltip_text="닫기";close.custom_minimum_size=Vector2(TOUCH,TOUCH);close.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	return close
static func with_icon(button: Button,kind: String,width: int=16,right: bool=false) -> void:
	button.icon=ArenaIcon.texture(kind);button.expand_icon=true;button.add_theme_constant_override("icon_max_width",width)
	button.icon_alignment=HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT

static func control_center(control: Control) -> Vector2:
	var point: Vector2=control.get_global_rect().get_center()
	var viewport: Viewport=control.get_viewport()
	if viewport is Window and viewport!=control.get_tree().root:point+=Vector2(viewport.position)
	return point
