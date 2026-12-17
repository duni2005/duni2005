class_name MultiNet
extends Node
## 멀티 대전 over the relay server (server/ in the repository: a Cloudflare Worker). 빠른 매칭
## pairs two waiting phones; 방 만들기 / 참가 use a room code. When both are in, the server gives
## each phone its seat and the match seed: seat 0 is the host (its match runs the phases and the
## battle, `remote` = 1), seat 1 the guest (its match follows; it replays the battle from the same
## seed and runs, and takes the host's result).
## Messages are JSON. Guest → host: rooms_ready / submit (with the guest's run) / next.
## Host → guest: round / prep / ready / battle (seed, deployments and the host's run) / result /
## over. Turning points: tp_play / tp_stance / tp_ready (guest → host), tp_resolve (host → guest,
## the log of both players' plays). Either way: profile (icon, name and game version, at the start) and chat (a MultiMatch.CHAT line). The server tells either phone when the other has left.
signal status(text: String)
## The match is on: `game` is set up for this phone's seat.
signal started
## The connection is over before or during the match (reason for the player).
signal ended(reason: String)
const DEFAULT_SERVER: String = "duni-arena-multi.ted894ted.workers.dev"
const SETTINGS: String = "user://multi.cfg"
const PING_EVERY: float = 20
## Host: its battle clock goes to the guest this often (s), so the guest's replay keeps step.
const TICK_EVERY: float = .25
var tick: float = 0
const BUFFER: int = 1 << 23
var ws: WebSocketPeer
var server: String = ""
var code: String = ""
var create: bool = false
var quick: bool = false
var retries: int = 0
var seat: int = -1
var game: MultiMatch
var ping: float = 0
var last_sent: Dictionary = {}
var open_state: int = WebSocketPeer.STATE_CLOSED

## The player's 멀티 대전 profile: {icon (a unit type, -1: none), name}.
static func saved_profile() -> Dictionary:
	var cfg := ConfigFile.new();cfg.load(SETTINGS)
	return {"icon": int(cfg.get_value("profile", "icon", -1)), "name": String(cfg.get_value("profile", "name", "플레이어"))}
static func save_profile(icon: int, name: String) -> void:
	var cfg := ConfigFile.new();cfg.load(SETTINGS);cfg.set_value("profile", "icon", icon);cfg.set_value("profile", "name", name.strip_edges().left(MultiMatch.NAME_LIMIT));cfg.save(SETTINGS)

static func saved_server() -> String:
	var cfg := ConfigFile.new()
	return String(cfg.get_value("multi", "server", DEFAULT_SERVER)) if cfg.load(SETTINGS) == OK else DEFAULT_SERVER
static func save_server(address: String) -> void:
	var cfg := ConfigFile.new();cfg.load(SETTINGS);cfg.set_value("multi", "server", address);cfg.save(SETTINGS)

## "host.workers.dev", "https://…" or "ws://127.0.0.1:8787" → a WebSocket base.
static func base_url(address: String) -> String:
	var a: String = address.strip_edges().trim_suffix("/")
	if a.begins_with("https://"):return "wss://" + a.substr(8)
	if a.begins_with("http://"):return "ws://" + a.substr(7)
	if a.begins_with("ws://") or a.begins_with("wss://"):return a
	return "wss://" + a

static func new_code() -> String:
	const ALPHABET: String = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
	var out: String = ""
	for i in range(5):out += ALPHABET[randi() % ALPHABET.length()]
	return out

func find_match(address: String) -> void:
	server = base_url(address);quick = true;_open("/quick")
	status.emit("상대를 찾는 중")
func host_room(address: String) -> void:
	server = base_url(address);quick = false;code = new_code();create = true;_open_room()
func join_room(address: String, room_code: String) -> void:
	server = base_url(address);quick = false;code = room_code.strip_edges().to_upper();create = false;retries = 0;_open_room()

func _open_room() -> void:
	_open("/room/%s%s" % [code, "?create=1" if create else ""])
	status.emit("방 코드 %s · 상대를 기다리는 중" % code if create else "방 %s에 참가하는 중" % code)

func _open(path: String) -> void:
	close()
	ws = WebSocketPeer.new();ws.inbound_buffer_size = BUFFER;ws.outbound_buffer_size = BUFFER;ws.max_queued_packets = 4096
	if ws.connect_to_url(server + path) != OK:ended.emit("서버에 연결할 수 없습니다")

func close() -> void:
	if ws != null and ws.get_ready_state() != WebSocketPeer.STATE_CLOSED:ws.close()
	ws = null;open_state = WebSocketPeer.STATE_CLOSED

func send(message: Dictionary) -> void:
	if ws != null and ws.get_ready_state() == WebSocketPeer.STATE_OPEN:ws.send_text(JSON.stringify(message, "", false, true))

func _process(dt: float) -> void:
	if ws == null:return
	ws.poll()
	var now: int = ws.get_ready_state()
	var peer: WebSocketPeer = ws
	if now == WebSocketPeer.STATE_OPEN or peer.get_available_packet_count() > 0:open_state = WebSocketPeer.STATE_OPEN
	# Messages that came in just before a close are still read.
	while ws == peer and peer.get_available_packet_count() > 0:
		var data = JSON.parse_string(peer.get_packet().get_string_from_utf8())
		if data is Dictionary:_received(data)
	if ws != peer:return
	if now == WebSocketPeer.STATE_OPEN:
		ping += dt
		if seat >= 0 and ping >= PING_EVERY:ping = 0;send({"t": "ping"})
		if seat == 0 and game != null and game.phase == MultiMatch.Phase.BATTLE and is_instance_valid(game.battle) and game.battle.started and not game.battle.finished:
			tick += dt
			if tick >= TICK_EVERY:tick = 0;send({"t": "tick", "round": game.round_no, "e": game.battle.clock.elapsed, "run": game.battle.clock.state == BattleClock.State.NORMAL})
	elif now == WebSocketPeer.STATE_CLOSED:
		var was: int = open_state;ws = null;open_state = now
		# Never opened: no server there. Closed in the match: the other phone is gone (the
		# lobby's own close after 매칭 is not).
		if was != WebSocketPeer.STATE_OPEN:ended.emit("서버에 연결할 수 없습니다")
		elif seat >= 0:_lost()

func _received(m: Dictionary) -> void:
	match String(m.get("t", "")):
		"waiting":pass
		"matched":
			code = String(m.code);create = bool(m.create);retries = 0
			_open_room.call_deferred()
		"error":
			# 빠른 매칭: the joiner can be in before the room's maker.
			if String(m.code) == "no_room" and retries < 5 and quick and not create:
				retries += 1;ws = null;open_state = WebSocketPeer.STATE_CLOSED;get_tree().create_timer(.6).timeout.connect(_open_room);return
			close()
			ended.emit({"full": "이미 두 명이 있는 방입니다", "no_room": "없는 방 코드입니다", "taken": "이미 사용 중인 방 코드입니다"}.get(String(m.code), "연결할 수 없습니다"))
		"start":_start(int(m.seat), int(m.seed))
		"left":_lost()
		"chat":if game != null:game.say(1 - seat, int(m.get("line", -1)))
		"profile":
			# Both phones run the same battle, so they must be on the same version (the battle rules
			# change between versions); a phone without one is older.
			if String(m.get("v", "")) != version():
				close();ended.emit("상대와 게임 버전이 다릅니다. 같은 버전으로 업데이트하세요.");return
			if game != null:game.set_profile(1 - seat, int(m.get("icon", -1)), String(m.get("name", "")))
		"ping":pass
		"tick":if game != null:game.clock_message(m)
		"tp_play", "tp_stance", "tp_ready", "tp_resolve":if game != null:game.turning_message(m)
		_:_play(m)

func _start(at: int, seed_value: int) -> void:
	seat = at
	game = MultiMatch.new(seed_value);game.local = seat
	game.said.connect(func(i, line):if i == seat:send({"t": "chat", "line": line}))
	game.turning_sent.connect(send)
	var mine: Dictionary = saved_profile();send({"t": "profile", "icon": mine.icon, "name": mine.name, "v": version()})
	if seat == 0:game.remote = 1;game.changed.connect(_host_changed)
	else:game.follower = true;game.sent.connect(_guest_sent)
	started.emit()

static func version() -> String:return str(ProjectSettings.get_setting("application/config/version", "dev"))
## The other phone has gone: the match is won.
func _lost() -> void:
	close()
	if game != null and game.phase != MultiMatch.Phase.OVER:ended.emit("상대가 나갔습니다");game._finish(seat)

# --- host ---------------------------------------------------------------------------------
func _host_changed() -> void:
	var key: Array = [game.phase, game.round_no]
	if last_sent.get("key", []) != key:
		last_sent.key = key
		match game.phase:
			MultiMatch.Phase.ROOMS:send({"t": "round", "round": game.round_no, "time": game.time_left})
			MultiMatch.Phase.PREP:send({"t": "prep", "time": game.time_left})
			MultiMatch.Phase.BATTLE:send({"t": "battle", "seed": game.battle_seed, "formations": [encode(game.formations[0]), encode(game.formations[1])], "state": game.snapshot(0)})
			MultiMatch.Phase.RESULT:send({"t": "result", "winner": game.last_winner, "units": game.outcome()})
			MultiMatch.Phase.OVER:send({"t": "over", "winner": game.winner})
	if last_sent.get("ready", []) != game.ready:
		# The host's run goes along, so the guest's view of it (HP, units) stays current.
		last_sent.ready = game.ready.duplicate();send({"t": "ready", "ready": game.ready, "state": game.snapshot(0)})

func _play(m: Dictionary) -> void:
	if game == null:return
	if seat == 0:
		var t: String = String(m.get("t", ""))
		if m.has("state"):game.load_state(1, m.state)
		match t:
			"rooms_ready":game.rooms_ready(1)
			"submit":game.submit(1, decode(m.get("formation", [])))
			"next":game.rewards[1] = [];game.next_ready(1)
		return
	if m.has("state"):game.load_state(0, m.state)
	if m.get("t", "") == "battle":
		m.formations = [decode(m.formations[0]), decode(m.formations[1])]
	game.follow(m)

# --- guest --------------------------------------------------------------------------------
func _guest_sent(message: Dictionary) -> void:
	var out: Dictionary = message.duplicate()
	if out.t in ["rooms_ready", "submit"]:out.state = game.snapshot(seat)
	if out.has("formation"):out.formation = encode(out.formation)
	send(out)

static func encode(formation: Array) -> Array:
	return formation.map(func(e):return [String(e.member_id), e.position.x, e.position.y])
static func decode(formation: Array) -> Array:
	return formation.map(func(e):return {"member_id": String(e[0]), "position": Vector2(float(e[1]), float(e[2]))})
