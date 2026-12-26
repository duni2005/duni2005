class_name MultiNet
extends Node
## 멀티 대전 over the relay server (server/ in the repository: a Cloudflare Worker). A room holds up
## to MultiMatch.MAX_PLAYERS players: people (each on a phone) and bots (played on the host's).
## 방 만들기 opens one (seat 0, the host; with no server it opens offline, bots only); 코드로 입장
## takes a free seat by its code; 빠른 매칭 takes a seat in a room that has one (or opens a room).
## Before the start the host keeps the room's `roster` ([{seat, name, icon}], seat -1 for a bot)
## from each newcomer's hello and sends it to everyone; 시작 (the host) sends the roster and the
## match seed, and the server starts every phone's match with them. Player i of the match is
## roster[i]; the host is player 0: its match runs the phases (`remotes` are the other people);
## the others' matches follow it.
## Messages are JSON; the server adds "s" (the sender's seat) and sends one to seat `to`, to
## everyone (`to` "all"), else from the host to everyone and from the others to the host.
## To the host: rooms_ready / submit (with the sender's run) / next / bresult (a battle's result
## from the phone that computed it). From the host: round / prep / ready / battle (seed,
## deployments, pairs and every player's run) / result / over. Within a battle of two people:
## tick (the computing phone's clock) and the turning point messages (tp_play / tp_stance /
## tp_ready one way, tp_log / tp_resolve the other). To everyone: chat. The server tells the
## phones when a seat has left ("gone"), is off the line ("away") or back ("back"), and when the
## room is over ("left"); a phone that dropped rejoins (`key`). When the host leaves a match, the
## lowest seat still in takes over ("host"): its match runs the phases from there.
signal status(text: String)
## The room's roster or code changed (the room page redraws).
signal room_changed
## The match is on: `game` is set up for this phone's seat.
signal started
## The connection is over before or during the match (reason for the player).
signal ended(reason: String)
## A line for the match screen while a phone is off the line ("" when all are back).
signal link(text: String)
const DEFAULT_SERVER: String = "duni-arena-multi.ted894ted.workers.dev"
const SETTINGS: String = "user://multi.cfg"
## In the match each phone pings the server (it answers "pong"); a phone that hears nothing for
## SILENCE s takes its line as dead (a socket can die without a close) and rejoins.
const PING_EVERY: float = 4
const SILENCE: float = 12
var heard: float = 0
## The phone that computes a battle of two people sends its clock to the other this often (s).
const TICK_EVERY: float = .25
var tick: float = 0
const BUFFER: int = 1 << 23
## 빠른 매칭: a room that turned out full is asked for again this many times, then a room is opened.
const QUICK_TRIES: int = 3
var ws: WebSocketPeer
var server: String = ""
var code: String = ""
var create: bool = false
var quick: bool = false
var quick_tries: int = 0
## Bumped by every close(): a retry timer from before (취소 in the meantime) does nothing.
var generation: int = 0
var seat: int = -1
## The host's seat (0 until the host leaves a match and another phone takes over).
var host_seat: int = 0
var game: MultiMatch
var ping: float = 0
var last_sent: Dictionary = {}
var open_state: int = WebSocketPeer.STATE_CLOSED
## The room before the start: its players ([{seat, name, icon}], seat -1: a bot).
var roster: Array = []
## A room page is open (this phone made it or took a seat in it).
var in_room: bool = false
## The host's room without a server: bots only.
var offline: bool = false
## Host: 시작 was sent (the server's "start" is on its way).
var begun: bool = false
## A dropped socket in the match rejoins the room with this seat key (from "start") for up to
## REJOIN_TIME s (the server holds the seat as long); what is sent meanwhile waits in `pending`.
const REJOIN_TIME: float = 55
const REJOIN_EVERY: float = 2
var key: String = ""
var rejoin_left: float = -1
var rejoin_wait: float = 0
var pending: Array = []
## Not the host: its last phase message, sent again after a rejoin if the phase is still the same.
var last_guest: Dictionary = {}
## Not the host: its last battle result (sent again to a new host).
var last_bresult: Dictionary = {}
## Host: the last round's result; the last turning point log of this phone's battle. Sent again
## when a phone comes back (a socket that died without a close lost what was relayed to it).
var last_result: Dictionary = {}
var last_tp: Dictionary = {}
## A (re)connect that hangs is dropped after CONNECT_TIMEOUT s and tried again.
const CONNECT_TIMEOUT: float = 8
var connecting: float = 0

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

static func version() -> String:return str(ProjectSettings.get_setting("application/config/version", "dev"))

## This phone's roster entry.
static func me_entry(at: int) -> Dictionary:
	var mine: Dictionary = saved_profile();return {"seat": at, "name": mine.name, "icon": mine.icon}
func is_host() -> bool:return seat == host_seat
func bots() -> int:return roster.filter(func(e):return int(e.seat) < 0).size()

# --- the room --------------------------------------------------------------------------------
## 방 만들기: this phone's room (seat 0) opens at once; without a server it stays offline.
func host_room(address: String) -> void:
	server = base_url(address);quick = false;code = new_code();create = true;offline = false
	seat = 0;in_room = true;roster = [me_entry(0)];room_changed.emit()
	_open_room()
## 코드로 입장.
func join_room(address: String, room_code: String) -> void:
	server = base_url(address);quick = false;quick_tries = 0;_join(room_code)
func _join(room_code: String) -> void:
	code = room_code.strip_edges().to_upper();create = false;offline = false;seat = -1;roster = [];_open_room()
## 빠른 매칭: a room with a free seat, else this phone's own room.
func find_match(address: String) -> void:
	server = base_url(address);quick = true;quick_tries = 0;_ask_lobby()
func _ask_lobby() -> void:
	code = "";create = false;_open("/quick");status.emit("방을 찾는 중")

func _open_room() -> void:
	_open("/room/%s%s" % [code, "?create=1" if create else ""])
	if not create:status.emit("방 %s에 들어가는 중" % code)

func _open(path: String) -> void:
	close()
	connecting = 0
	ws = WebSocketPeer.new();ws.inbound_buffer_size = BUFFER;ws.outbound_buffer_size = BUFFER;ws.max_queued_packets = 4096
	if ws.connect_to_url(server + path) != OK:ws = null;_no_server()

func close() -> void:
	if ws != null and ws.get_ready_state() != WebSocketPeer.STATE_CLOSED:ws.close()
	ws = null;open_state = WebSocketPeer.STATE_CLOSED;rejoin_left = -1;pending = [];generation += 1

## Leaving on purpose (나가기, 대전 포기, back from the match): the server tells the others.
func leave() -> void:
	send({"t": "bye"});close();key = "";in_room = false;roster = [];seat = -1;offline = false;begun = false;host_seat = 0

func send(message: Dictionary) -> void:
	if ws != null and ws.get_ready_state() == WebSocketPeer.STATE_OPEN and rejoin_left < 0:ws.send_text(JSON.stringify(message, "", false, true))
	elif rejoin_left >= 0 and not String(message.get("t", "")) in ["tick", "ping"]:pending.append(message)

## Host: a bot takes the next free place (the room takes MAX_PLAYERS in all).
func add_bot() -> bool:
	if not is_host() or roster.size() >= MultiMatch.MAX_PLAYERS or game != null:return false
	var types: Array = CharacterCatalog.playable()
	roster.append({"seat": -1, "name": "봇 %d" % (bots() + 1), "icon": types[randi() % types.size()]})
	_roster_changed();return true
## Host: a bot leaves the room.
func remove_bot(i: int) -> void:
	if not is_host() or i <= 0 or i >= roster.size() or int(roster[i].seat) >= 0 or game != null:return
	roster.remove_at(i)
	for k in range(roster.size()):
		if int(roster[k].seat) < 0:roster[k].name = "봇 %d" % (roster.slice(0, k + 1).filter(func(e):return int(e.seat) < 0).size())
	_roster_changed()
func _roster_changed() -> void:
	if is_host():
		send({"t": "roster", "roster": roster, "code": code, "v": version()})
		send({"t": "cap", "value": MultiMatch.MAX_PLAYERS - bots()})
	room_changed.emit()

## Host: 시작 (two players or more).
func start_match() -> bool:
	if not is_host() or roster.size() < 2 or game != null or begun:return false
	var seed_value: int = randi();begun = true
	if offline or ws == null or ws.get_ready_state() != WebSocketPeer.STATE_OPEN:_start(0, seed_value, roster.duplicate(true))
	else:send({"t": "begin", "seed": seed_value, "roster": roster})
	return true

## No server: the host's room goes on offline (bots only); a join or 빠른 매칭 ends.
func _no_server() -> void:
	if create and seat == 0 and game == null:
		offline = true;status.emit("서버에 연결할 수 없어 봇과만 대전할 수 있습니다");room_changed.emit();return
	ended.emit("서버에 연결할 수 없습니다")

# --- the line ----------------------------------------------------------------------------------
func _rejoining() -> bool:return rejoin_left >= 0
func _rejoin_start() -> void:
	ws = null;open_state = WebSocketPeer.STATE_CLOSED;rejoin_left = REJOIN_TIME;rejoin_wait = 0;link.emit("연결이 끊겨 다시 연결하는 중")
func _rejoin_step(dt: float) -> void:
	rejoin_left -= dt;rejoin_wait -= dt
	if rejoin_left <= 0:_gone("연결이 끊겨 대전이 끝났습니다");return
	if rejoin_wait > 0:return
	rejoin_wait = REJOIN_EVERY
	var queued: Array = pending;var left: float = rejoin_left
	_open("/room/%s?seat=%d&key=%s" % [code, seat, key]);pending = queued;rejoin_left = left
## This phone could not get back (or the room is over): its match ends.
func _gone(reason: String) -> void:
	close();key = "";link.emit("")
	if game != null and game.phase != MultiMatch.Phase.OVER:ended.emit(reason);game._finish(game.winner)
func _in_match() -> bool:return seat >= 0 and key != "" and game != null and game.phase != MultiMatch.Phase.OVER

func _process(dt: float) -> void:
	if ws == null and _rejoining():_rejoin_step(dt);return
	if ws == null:return
	ws.poll()
	var now: int = ws.get_ready_state()
	var peer: WebSocketPeer = ws
	if now == WebSocketPeer.STATE_OPEN or peer.get_available_packet_count() > 0:open_state = WebSocketPeer.STATE_OPEN
	# Messages that came in just before a close are still read.
	while ws == peer and peer.get_available_packet_count() > 0:
		heard = 0
		var data = JSON.parse_string(peer.get_packet().get_string_from_utf8())
		if data is Dictionary:_received(data)
	if ws != peer:return
	# The rejoin time also runs while a reconnect is under way; one that hangs is tried again.
	if _rejoining():
		rejoin_left -= dt
		if rejoin_left <= 0:_gone("연결이 끊겨 대전이 끝났습니다");return
	if now == WebSocketPeer.STATE_CONNECTING:
		connecting += dt
		if connecting >= CONNECT_TIMEOUT:
			peer.close()
			if _in_match():
				if _rejoining():ws = null;open_state = WebSocketPeer.STATE_CLOSED;rejoin_wait = 0
				else:_rejoin_start()
			else:ws = null;open_state = WebSocketPeer.STATE_CLOSED;_no_server()
			return
	if now == WebSocketPeer.STATE_OPEN and _in_match() and not _rejoining():
		heard += dt
		if heard >= SILENCE:heard = 0;peer.close();_rejoin_start();return
	if now == WebSocketPeer.STATE_OPEN:
		ping += dt
		if seat >= 0 and ping >= PING_EVERY:ping = 0;send({"t": "ping"})
		# The phone that computes a battle sends its clock: the other player's replay keeps pace
		# with it, and so does anyone watching it.
		# The host's unseen battles (bots only) send theirs too, for anyone watching them.
		if game != null and game.phase == MultiMatch.Phase.BATTLE:
			tick += dt
			if tick >= TICK_EVERY:
				tick = 0
				for p in game.battles:
					var b = game.battles[p]
					if not is_instance_valid(b) or not b.started or b.finished or game.authority(p) != game.local:continue
					if b == game.battle and _partner_seat() < 0 and game.count <= 2:continue
					send({"t": "tick", "to": "all", "pair": p, "round": game.round_no, "e": b.clock.elapsed, "run": b.clock.state == BattleClock.State.NORMAL})
	elif now == WebSocketPeer.STATE_CLOSED:
		var was: int = open_state;ws = null;open_state = now
		# In the match: a dropped line (or a failed rejoin) tries again; the server's own close
		# codes say the room is over (4000) or this seat is no longer held (4010).
		if _in_match():
			match peer.get_close_code():
				4000:_gone("방장이 나가 대전이 끝났습니다")
				4010:_gone("연결이 끊겨 대전이 끝났습니다")
				_:if not _rejoining():_rejoin_start()
			return
		# The lobby closes its socket after its answer.
		if quick and code.is_empty() and was == WebSocketPeer.STATE_OPEN:return
		if was != WebSocketPeer.STATE_OPEN:_no_server();return
		if in_room and game == null and peer.get_close_code() != 4000:
			if is_host():offline = true;status.emit("서버와 연결이 끊겼습니다");room_changed.emit()
			else:in_room = false;ended.emit("방과 연결이 끊겼습니다")

func _received(m: Dictionary) -> void:
	var from: int = int(m.get("s", -1))
	match String(m.get("t", "")):
		"room":
			# 빠른 매칭: a room with a free seat.
			_join.call_deferred(String(m.code))
		"none":
			# No room to join: this phone's own (others' 빠른 매칭 find it).
			host_room.call_deferred(server)
		"error":
			var why: String = String(m.get("code", ""))
			if quick and why in ["no_room", "full", "started"]:
				quick_tries += 1
				if quick_tries < QUICK_TRIES:_ask_lobby.call_deferred()
				else:host_room.call_deferred(server)
				return
			if why == "taken" and create:code = new_code();_open_room.call_deferred();return
			if _rejoining():_gone("연결이 끊겨 대전이 끝났습니다");return
			close();in_room = false
			ended.emit({"full": "자리가 없는 방입니다", "no_room": "없는 방 코드입니다", "started": "이미 시작한 방입니다"}.get(why, "연결할 수 없습니다"))
		"joined":
			seat = int(m.seat);in_room = true;status.emit("")
			if is_host():_roster_changed()
			else:
				var mine: Dictionary = saved_profile();send({"t": "hello", "name": mine.name, "icon": mine.icon, "v": version()})
				room_changed.emit()
		"arrive":pass
		"hello":
			if not is_host() or game != null:return
			# Every phone runs the same battles, so all must be on the same version.
			if String(m.get("v", "")) != version():send({"t": "refuse", "to": from});return
			var entry: Dictionary = {"seat": from, "name": String(m.get("name", "")).left(MultiMatch.NAME_LIMIT), "icon": int(m.get("icon", -1))}
			var at: int = roster.find_custom(func(e):return int(e.seat) == from)
			if at >= 0:roster[at] = entry
			elif roster.size() < MultiMatch.MAX_PLAYERS:roster.append(entry)
			_roster_changed()
		"refuse":
			close();in_room = false;ended.emit("방장과 게임 버전이 다릅니다. 같은 버전으로 업데이트하세요.")
		"roster":
			if is_host() or game != null:return
			if String(m.get("v", "")) != version():close();in_room = false;ended.emit("방장과 게임 버전이 다릅니다. 같은 버전으로 업데이트하세요.");return
			roster = m.get("roster", []);room_changed.emit()
		"gone":
			var who: int = int(m.get("seat", -1))
			if game == null:
				if is_host():roster = roster.filter(func(e):return int(e.seat) != who);_roster_changed()
				return
			var i: int = index_of(who)
			if is_host() and i >= 0:game.player_left(i)
			elif i >= 0:game.release_turning(i)
		"left":
			if game == null:close();in_room = false;ended.emit("방장이 방을 닫았습니다");return
			_gone("방장이 나가 대전이 끝났습니다")
		"host":_new_host(int(m.get("seat", 0)))
		"start":key = String(m.get("key", ""));_start(int(m.seat), int(m.seed), m.get("roster", roster))
		"resumed":_resumed()
		"away":link.emit("%s 연결 대기 중" % _name(int(m.get("seat", -1))))
		"back":
			link.emit("")
			# A phone is back: what it may have missed goes again.
			if is_host():_host_resend()
			else:_guest_resend()
		"chat":if game != null:game.say(index_of(from), int(m.get("line", -1)))
		"ping", "pong":pass
		"tick":if game != null:game.clock_message(m)
		"tp_play", "tp_stance", "tp_ready", "tp_log", "tp_refused", "tp_resolve", "tp_copy":if game != null:game.turning_message(m)
		_:_play(m, from)

## The host has left the match: seat `at` runs it now. That phone takes over the phases (and the
## bots); the others send it again what the old host may have had from them.
func _new_host(at: int) -> void:
	var old: int = host_seat;host_seat = at
	if game == null:return
	game.host_index = index_of(at)
	if is_host():
		if game.sent.is_connected(_guest_sent):game.sent.disconnect(_guest_sent)
		if not game.changed.is_connected(_host_changed):game.changed.connect(_host_changed)
		last_sent = {};last_result = {}
		game.take_over(index_of(old), range(roster.size()).filter(func(i):return i != game.local and int(roster[i].seat) >= 0 and int(roster[i].seat) != old))
	else:
		_guest_resend()
		if not last_bresult.is_empty() and int(last_bresult.get("round", -1)) == game.round_no:send(last_bresult)

func index_of(at: int) -> int:return roster.find_custom(func(e):return int(e.seat) == at)
func _name(at: int) -> String:
	var i: int = index_of(at);return String(roster[i].name) if i >= 0 else "플레이어"
## The seat of the other person in this phone's battle (-1: a bot, a 분신 or none).
func _partner_seat() -> int:
	if game == null:return -1
	var p: int = game.pair_of(game.local)
	if p < 0 or game.pairs[p].ghost:return -1
	var other: int = game.opponent(game.local)
	if other < 0 or other >= roster.size():return -1
	return int(roster[other].seat)
func _to_partner(message: Dictionary) -> void:
	var at: int = _partner_seat()
	if at >= 0:message.to = at;send(message)

func _start(at: int, seed_value: int, players: Array) -> void:
	seat = at;roster = players;in_room = false
	game = MultiMatch.new(seed_value, roster.size());game.local = index_of(seat)
	for i in range(roster.size()):
		game.set_profile(i, int(roster[i].get("icon", -1)), String(roster[i].get("name", "")))
		if int(roster[i].seat) < 0:game.bots.append(MultiBot.new(i))
	game.said.connect(func(i, line):if i == game.local:send({"t": "chat", "to": "all", "line": line}))
	game.turning_sent.connect(func(m):
		# A turning point's log goes to everyone (players watching the battle repeat it too).
		if String(m.get("t", "")) != "tp_resolve":_to_partner(m);return
		last_tp = m
		var out: Dictionary = m.duplicate();out.to = "all";send(out))
	if is_host():
		game.remotes.assign(range(roster.size()).filter(func(i):return i != 0 and int(roster[i].seat) >= 0))
		game.changed.connect(_host_changed);game._bots_act()
	else:
		game.follower = true;game.sent.connect(_guest_sent)
	started.emit()

## Back in the room: what waited goes out, and the phase message the others may have missed.
func _resumed() -> void:
	rejoin_left = -1;heard = 0;link.emit("")
	var queued: Array = pending;pending = []
	for message in queued:send(message)
	if game == null:return
	if is_host():_host_resend()
	else:_guest_resend()
## Host: the current phase (and the last result and turning point log, which carry their round).
func _host_resend() -> void:
	if game == null:return
	if not last_result.is_empty() and game.phase != MultiMatch.Phase.RESULT:send(last_result)
	last_sent = {};_host_changed()
	if not last_tp.is_empty():_to_partner(last_tp.duplicate())
## Not the host: its last phase message, if it is still waiting on it.
func _guest_resend() -> void:
	if game != null and not last_guest.is_empty() and last_guest.get("phase") == game.phase and game.ready[game.local]:send(last_guest.message)
	if not last_tp.is_empty():_to_partner(last_tp.duplicate())

# --- host ---------------------------------------------------------------------------------
func _host_changed() -> void:
	var k: Array = [game.phase, game.round_no]
	if last_sent.get("key", []) != k:
		last_sent.key = k
		match game.phase:
			MultiMatch.Phase.ROOMS:send({"t": "round", "round": game.round_no, "time": game.time_left, "pairs": game.pairs, "out": game.out, "places": game.places})
			MultiMatch.Phase.PREP:send({"t": "prep", "time": game.time_left, "pairs": game.pairs, "out": game.out, "places": game.places})
			MultiMatch.Phase.BATTLE:
				var states: Dictionary = {}
				for i in range(game.count):states[str(i)] = game.snapshot(i)
				send({"t": "battle", "seed": game.battle_seed, "formations": game.formations.map(func(f):return encode(f)), "pairs": game.pairs, "out": game.out, "places": game.places, "states": states})
			MultiMatch.Phase.RESULT:
				last_result = {"t": "result", "round": game.round_no, "results": _results()};send(last_result)
			MultiMatch.Phase.OVER:send({"t": "over", "round": game.round_no, "results": _results(), "winner": game.winner, "out": game.out, "places": game.places})
	if last_sent.get("ready", []) != game.ready:
		last_sent.ready = game.ready.duplicate();send({"t": "ready", "ready": game.ready, "out": game.out, "places": game.places})
func _results() -> Array:return range(game.pairs.size()).map(func(p):return game.results.get(p, {"winner": -1, "units": [{}, {}]}))

func _play(m: Dictionary, from: int = -1) -> void:
	if game == null:return
	if is_host():
		var i: int = index_of(from)
		if i < 0 or i == game.local:return
		if m.has("state"):game.load_state(i, m.state)
		match String(m.get("t", "")):
			"rooms_ready":game.rooms_ready(i)
			"submit":game.submit(i, decode(m.get("formation", [])))
			"next":game.rewards[i] = [];game.next_ready(i)
			"bresult":if int(m.get("round", -1)) == game.round_no:game.battle_done(int(m.pair), int(m.winner), m.get("units", [{}, {}]))
		return
	# A phase message sent again after a rejoin: the battle is already on.
	if m.get("t", "") == "battle" and game.phase == MultiMatch.Phase.BATTLE:return
	if m.has("states"):
		for k in m.states:
			if int(k) != game.local:game.load_state(int(k), m.states[k])
	if m.has("state") and m.get("t", "") == "ready":game.load_state(index_of(from), m.state)
	if m.get("t", "") == "battle":m.formations = m.formations.map(func(f):return decode(f))
	game.follow(m)

# --- not the host -------------------------------------------------------------------------
func _guest_sent(message: Dictionary) -> void:
	var out: Dictionary = message.duplicate()
	if out.t in ["rooms_ready", "submit"]:out.state = game.snapshot(game.local)
	if out.has("formation"):out.formation = encode(out.formation)
	if out.t != "bresult":last_guest = {"phase": game.phase, "message": out}
	else:last_bresult = out
	send(out)

static func encode(formation: Array) -> Array:
	return formation.map(func(e):return [String(e.member_id), e.position.x, e.position.y])
static func decode(formation: Array) -> Array:
	return formation.map(func(e):return {"member_id": String(e[0]), "position": Vector2(float(e[1]), float(e[2]))})
