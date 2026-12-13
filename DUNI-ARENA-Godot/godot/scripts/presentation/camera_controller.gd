class_name ArenaCameraController
extends RefCounted
## Read-only spectator framing from dist/spectator.js. No actor/Clock/RNG writes.
const MAX_ZOOM: float=2.2
const PRESENTATION_ZOOM: float=1.12
const VIEW_ZOOM_LIMIT: float=2.5
## Turning point overview: the whole arena with a margin, so HP bars of units at the edges show.
const TURNING_ZOOM: float=.86
var offset:=Vector2.ZERO
var strength: float=0
var age: float=0
var zoom: float=1
var pan:=Vector2.ZERO
## Side of the map in arena units (ArenaMap). The screen always shows view units across at zoom
## 1, so characters keep their size; on a bigger map the camera travels over it.
var side: float=800
const VIEW: float=800
## Arena units across the screen at zoom 1 for this battle (ArenaMap.VIEWS): a bigger map shows
## more of itself, so its characters look a little smaller.
var view: float=VIEW
func view_mid() -> Vector2:return Vector2.ONE*view*.5
## Big maps: the camera may pull back only this far to keep a spread-out fight in view.
const BIG_MIN_ZOOM: float=.85
var center:=Vector2(400,400)
var focus_point:=Vector2(400,400)
var focus_remaining: float=0
var finale_remaining: float=0
var framing: Dictionary={}
var body_bounds: Rect2
var overview_age: float=-1
var overview_zoom: float=1
var overview_center:=Vector2(400,400)
## Player zoom (pinch / wheel / drag) on top of the framing camera (ViewZoom, in the view's units).
## The board tells it what part of the view the screen shows (sync_user); zoomed in, the screen
## stays on the garden and its fringe, so the field keeps filling the screen.
var user:=ViewZoom.new()
const USER_ZOOM_MAX: float=2.6
## In battle (not at a turning point) a zoom eases back by itself after USER_HOLD s untouched.
const USER_HOLD: float=2.5
const USER_RETURN_RATE: float=2.2
## Garden fringe (arena units) the zoomed screen may show beyond the field's edge.
const USER_FRINGE: float=60
var user_zoom: float:
	get:return user.zoom
## Pinch limit right now (turning point: USER_ZOOM_MAX; in battle: by map, ArenaMap.ZOOMS).
var user_zoom_max: float:
	get:return user.max_zoom
	set(value):user.max_zoom=value
func mid() -> Vector2:return Vector2.ONE*side*.5
func user_zoom_by(factor: float,screen_point: Vector2) -> void:user.zoom_by(factor,screen_point)
func user_pan_by(screen_delta: Vector2) -> void:user.pan_by(screen_delta)
func user_relax(real_delta: float,limit: float=1,rate: float=6) -> void:user.relax(real_delta,limit,rate)
## The view units the screen shows, and the garden (with its fringe) as the framing camera now
## places it: the bounds the player's zoom keeps to.
func sync_user(visible: Rect2) -> void:
	user.visible=visible
	var base_at: Vector2=view_mid()*(1-zoom)+pan
	user.content=Rect2(base_at+Vector2.ONE*(-USER_FRINGE)*zoom,Vector2.ONE*(side+USER_FRINGE*2)*zoom)
	user.clamp_center()
func advance_overview(real_delta: float,duration: float=2.0,target_zoom: float=1) -> void:
	# TP's two real-second slowdown reveals the entire logical arena.
	# Read-only camera interpolation; the simulation clock remains authoritative.
	if overview_age<0:overview_age=0;overview_zoom=zoom;overview_center=center
	overview_age+=maxf(0,real_delta)
	var t: float=clampf(overview_age/maxf(.01,duration),0,1);t=t*t*(3-2*t)
	zoom=lerpf(overview_zoom,target_zoom,t);center=overview_center.lerp(mid(),t)
	pan=(view_mid()-center)*zoom;offset=Vector2.ZERO;strength=0
static func bounds(rows: Array,padding: float=0,predict: bool=false) -> Rect2:
	var lower:=Vector2(INF,INF);var upper:=Vector2(-INF,-INF)
	for row in rows:
		var at: Vector2=row.position;var velocity: Vector2=row.get("velocity",Vector2.ZERO);var scale: float=row.get("scale",1.0)
		if not at.is_finite() or not velocity.is_finite() or not is_finite(scale):continue
		var ahead: Vector2=at+Vector2(clampf(velocity.x*.25,-55,55),clampf(velocity.y*.25,-55,55)) if predict else at
		var left:=Vector2(32*scale+padding,52*scale+padding);var right:=Vector2(32*scale+padding,36*scale+padding)
		lower=lower.min(at-left).min(ahead-left);upper=upper.max(at+right).max(ahead+right)
	return Rect2(lower,upper-lower) if lower.is_finite() else Rect2()
static func framing_for(rows: Array,view_units: float=VIEW) -> Dictionary:
	var box: Rect2=bounds(rows,48,true)
	if box.size==Vector2.ZERO:return {}
	return {"center":box.get_center(),"zoom":minf(MAX_ZOOM,view_units/maxf(1,maxf(box.size.x,box.size.y)))}
func set_framing(rows: Array) -> void:
	framing=framing_for(rows,view);body_bounds=bounds(rows,12)
	if not framing.is_empty():framing.zoom=minf(VIEW_ZOOM_LIMIT,float(framing.zoom)*PRESENTATION_ZOOM)
func impact(value: float,point: Vector2) -> void:
	if GameSettings.shake_level<=0:return
	value*=GameSettings.shake_scale()
	strength=maxf(strength,minf(value,12*GameSettings.shake_scale()));age=0;focus_point=point
func focus(point: Vector2,duration: float=.7) -> void:
	focus_point=point;focus_remaining=duration
func finish(point: Vector2) -> void:
	focus_point=point;finale_remaining=1.55
func advance(real_delta: float,paused: bool=false,paused_zoom: float=1) -> void:
	overview_age=-1
	var dt: float=maxf(0,real_delta)
	age+=dt;strength=maxf(0,strength-dt*22);focus_remaining=maxf(0,focus_remaining-dt)
	if paused:
		# A bigger map holds its view while paused instead of jumping to the middle.
		if side>view:offset=Vector2.ZERO;pan=(view_mid()-center)*zoom;return
		offset=Vector2.ZERO;zoom=paused_zoom;pan=Vector2.ZERO;center=mid();return
	var finale: bool=finale_remaining>0
	finale_remaining=maxf(0,finale_remaining-dt)
	offset=(Vector2(sin(age*61),cos(age*47))*.7+(mid()-focus_point).normalized()*.3)*strength
	if not framing.is_empty() or finale:
		var target: Vector2=focus_point if finale else framing.center
		var target_zoom: float=2.8 if finale else framing.zoom
		center=center.lerp(target,1-exp(-dt*(8 if finale else 2.7)))
		var rate: float=8 if finale else 5 if target_zoom<zoom else 1.5
		zoom=lerpf(zoom,target_zoom,1-exp(-dt*rate))
		if not finale and body_bounds.size!=Vector2.ZERO:
			var edge: float=maxf(maxf(center.x-body_bounds.position.x,body_bounds.end.x-center.x),maxf(center.y-body_bounds.position.y,body_bounds.end.y-center.y))
			zoom=minf(zoom,view*.5/maxf(1,edge))
		if side>view:
			zoom=maxf(zoom,BIG_MIN_ZOOM)
			# Stay over the garden: a little of the fringe may show, never the void.
			var half: float=view*.5/zoom-60
			center=center.clamp(Vector2.ONE*minf(half,side*.5),Vector2.ONE*maxf(side-half,side*.5))
		pan=(view_mid()-center)*zoom
	else:
		# Standalone impact/focus remains useful for preview and isolated effects.
		zoom=lerpf(zoom,1.028 if focus_remaining>0 else 1,clampf(dt*12,0,1))
		pan=(view_mid()-center)*zoom+(center-focus_point)*(.025 if focus_remaining>0 else 0.0)
## 멀티 대전 guest: the picture is mirrored left-right so its own side stands on the left.
var mirror: bool=false
func transform() -> Transform2D:
	var base:=Transform2D(0,Vector2.ONE*zoom,0,view_mid()*(1-zoom)+offset+pan)
	if mirror:base=Transform2D(Vector2(-1,0),Vector2(0,1),Vector2(view,0))*base
	if user.zoom<=1.001:return base
	return user.transform()*base
func reset() -> void:
	user.reset();overview_age=-1;zoom=1;pan=Vector2.ZERO;offset=Vector2.ZERO;strength=0;focus_remaining=0;finale_remaining=0;age=0;center=mid();focus_point=center;framing.clear();body_bounds=Rect2()
