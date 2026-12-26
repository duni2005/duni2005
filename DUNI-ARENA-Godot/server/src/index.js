// DUNI ARENA 멀티 대전 relay (rooms of up to 4 people; bots are played on the host's phone).
//   GET /room/<CODE>?create=1  WebSocket: the room's maker (seat 0, the host) opens the room.
//   GET /room/<CODE>           WebSocket: another person takes the lowest free seat (1-3); the
//                              host is told {"t":"arrive","seat"}.
//   GET /quick                 WebSocket: answers {"t":"room","code"} with a room that has a free
//                              seat and has not started, or {"t":"none"} (the phone then opens its own).
// Every socket in a room first gets {"t":"joined","seat"}. Before the start the host sends
// {"t":"cap","value"} (how many people the room takes: 4 less its bots) and {"t":"begin","seed",
// "roster"}: the room then closes to newcomers and each seat gets {"t":"start","seat","key","seed",
// "roster"}. Any other message is relayed with "s" (the sender's seat) set: to seat `to` (a
// number), to everyone else (`to` "all"), else from the host to everyone and from the others to
// the host. A seat that leaves is announced with {"t":"gone","seat"}. When the host leaves before
// the start, or with nobody else left, the room ends ({"t":"left"} to everyone); in a started match
// the lowest seat still in becomes the host ({"t":"host","seat"} to everyone, then "gone" for the
// old one). A dropped phone may rejoin (Room). The host computes the match.
import { DurableObject } from "cloudflare:workers";

const CODE = /^[A-Z0-9]{4,8}$/;
const ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
const SEATS = 4;

function code(length = 5) {
  const bytes = crypto.getRandomValues(new Uint8Array(length));
  return Array.from(bytes, (b) => ALPHABET[b % ALPHABET.length]).join("");
}

function send(ws, message) {
  try { ws.send(typeof message === "string" ? message : JSON.stringify(message)); } catch (e) { /* already closed */ }
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (request.headers.get("Upgrade") !== "websocket") {
      return new Response("DUNI ARENA multi", { status: url.pathname === "/" ? 200 : 426 });
    }
    if (url.pathname === "/quick") {
      return env.LOBBY.get(env.LOBBY.idFromName("quick")).fetch(request);
    }
    const match = url.pathname.match(/^\/room\/([A-Za-z0-9]+)$/);
    if (!match || !CODE.test(match[1].toUpperCase())) return new Response("bad room", { status: 400 });
    return env.ROOMS.get(env.ROOMS.idFromName(match[1].toUpperCase())).fetch(request);
  },
};

export class Room extends DurableObject {
  // A seat whose phone drops (app in the background, a network blip, a redeploy) is held for
  // GRACE ms in a started match: the others get {"t":"away","seat"}, messages for the seat are
  // kept, and the phone may rejoin with /room/<CODE>?seat=N&key=K (the key from "start"). It then
  // gets {"t":"resumed"} and the kept messages; the others get {"t":"back","seat"}. A seat not
  // back in time, or one that says {"t":"bye"}, is gone.
  static GRACE = 60000;

  seated(seat) {
    return this.ctx.getWebSockets().find((ws) => ws.deserializeAttachment()?.seat === seat);
  }
  sockets() {
    return this.ctx.getWebSockets().filter((ws) => ws.deserializeAttachment());
  }
  others(seat) {
    return this.sockets().filter((ws) => ws.deserializeAttachment().seat !== seat);
  }

  // Tells the quick-match lobby whether this room takes a newcomer.
  async publish(forceClosed = false) {
    const room = await this.ctx.storage.get("code");
    if (!room) return;
    let open = false;
    if (!forceClosed) {
      const started = await this.ctx.storage.get("keys");
      const cap = (await this.ctx.storage.get("cap")) ?? SEATS;
      open = !started && !!this.seated(0) && this.sockets().length < cap;
    }
    try {
      await this.env.LOBBY.get(this.env.LOBBY.idFromName("quick")).fetch(`https://lobby/list?code=${room}&open=${open ? 1 : 0}`);
    } catch (e) { /* the lobby is only a hint */ }
  }

  async fetch(request) {
    const url = new URL(request.url);
    const params = url.searchParams;
    const room = url.pathname.split("/").pop().toUpperCase();
    const create = params.get("create") === "1";
    const pair = new WebSocketPair();
    const [client, server] = Object.values(pair);
    this.ctx.acceptWebSocket(server);
    if (params.has("seat")) {
      await this.rejoin(server, Number(params.get("seat")), params.get("key") || "");
      return new Response(null, { status: 101, webSocket: client });
    }
    const open = this.sockets().filter((ws) => ws !== server);
    const refuse = async (why, close) => {
      send(server, { t: "error", code: why });
      server.close(close, why);
    };
    if (create) {
      if (open.length > 0) await refuse("taken", 4009);
      else {
        await this.ctx.storage.deleteAll();
        await this.ctx.storage.put("code", room);
        server.serializeAttachment({ seat: 0 });
        send(server, { t: "joined", seat: 0 });
        await this.publish();
      }
    } else if (!this.seated(0)) {
      await refuse("no_room", 4004);
      await this.publish(true);
    } else if (await this.ctx.storage.get("keys")) {
      await refuse("started", 4002);
    } else if (open.length >= ((await this.ctx.storage.get("cap")) ?? SEATS)) {
      await refuse("full", 4001);
    } else {
      let seat = 1;
      while (seat < SEATS && this.seated(seat)) seat++;
      server.serializeAttachment({ seat });
      send(server, { t: "joined", seat });
      send(this.seated(0), { t: "arrive", seat });
      await this.publish();
    }
    return new Response(null, { status: 101, webSocket: client });
  }

  async rejoin(server, seat, key) {
    const keys = await this.ctx.storage.get("keys");
    const seats = (await this.ctx.storage.get("seats")) || [];
    if (!keys || !seats.includes(seat) || keys[seat] !== key) {
      send(server, { t: "error", code: "expired" });
      server.close(4010, "expired");
      return;
    }
    const old = this.seated(seat);
    if (old) {
      old.serializeAttachment(null);
      try { old.close(4011, "replaced"); } catch (e) { /* closed */ }
    }
    server.serializeAttachment({ seat });
    await this.ctx.storage.delete("away" + seat);
    send(server, { t: "resumed" });
    const kept = await this.ctx.storage.list({ prefix: "q" + seat + ":" });
    for (const message of kept.values()) send(server, message);
    await this.ctx.storage.delete([...kept.keys()]);
    for (const ws of this.others(seat)) send(ws, { t: "back", seat });
    // Seats of the match whose phones are not here now are away.
    for (const s of seats) {
      if (s !== seat && !this.seated(s)) await this.away(s);
    }
  }

  // The seat's phone is gone for now: tell the others and wait GRACE for it.
  async away(seat) {
    if (!(await this.ctx.storage.get("away" + seat))) await this.ctx.storage.put("away" + seat, Date.now() + Room.GRACE);
    for (const ws of this.others(seat)) send(ws, { t: "away", seat });
    const until = await this.ctx.storage.get("away" + seat);
    const alarm = await this.ctx.storage.getAlarm();
    if (!alarm || alarm > until) await this.ctx.storage.setAlarm(until);
  }

  async webSocketMessage(ws, message) {
    const from = ws.deserializeAttachment();
    if (!from) return;
    let data = null;
    try { data = JSON.parse(message); } catch (e) { return; }
    if (!data || typeof data !== "object") return;
    const type = data.t || "";
    if (type === "bye") { await this.gone(from.seat, ws); return; }
    // The phones' heartbeat: answered here, so a phone hears the server while the others are away.
    if (type === "ping") { send(ws, { t: "pong" }); return; }
    const started = await this.ctx.storage.get("keys");
    if (type === "cap") {
      if (from.seat === 0 && !started) {
        await this.ctx.storage.put("cap", Math.max(1, Math.min(SEATS, Number(data.value) || SEATS)));
        await this.publish();
      }
      return;
    }
    if (type === "begin") {
      if (from.seat !== 0 || started) return;
      const seats = this.sockets().map((s) => s.deserializeAttachment().seat).sort();
      const keys = {};
      for (const s of seats) keys[s] = code(12);
      await this.ctx.storage.put({ keys, seats });
      for (const s of this.sockets()) {
        const seat = s.deserializeAttachment().seat;
        send(s, { t: "start", seat, key: keys[seat], seed: data.seed, roster: data.roster });
      }
      await this.publish(true);
      return;
    }
    data.s = from.seat;
    const text = JSON.stringify(data);
    const host = (await this.ctx.storage.get("host")) || 0;
    let targets;
    if (typeof data.to === "number") targets = [data.to];
    else if (data.to === "all" || from.seat === host) targets = [0, 1, 2, 3].filter((s) => s !== from.seat);
    else targets = [host];
    await this.relay(targets, text, type, started);
  }

  // `text` to these seats; in a started match a seat that is away keeps it (not the battle clock).
  async relay(targets, text, type, started) {
    const seats = started ? (await this.ctx.storage.get("seats")) || [] : [];
    for (const target of targets) {
      const other = this.seated(target);
      if (other) { send(other, text); continue; }
      // Kept for a seat of the match that is away (not the battle clock).
      if (started && seats.includes(target) && type !== "tick") {
        const n = ((await this.ctx.storage.get("qn" + target)) || 0) + 1;
        await this.ctx.storage.put({ ["qn" + target]: n, ["q" + target + ":" + String(n).padStart(8, "0")]: text });
      }
    }
  }

  async webSocketClose(ws) { await this.drop(ws); }
  async webSocketError(ws) { await this.drop(ws); }

  // A socket closed without "bye": in a started match the seat is held, else it has left.
  async drop(ws) {
    const info = ws.deserializeAttachment();
    try { ws.close(1000, "dropped"); } catch (e) { /* closed */ }
    if (!info) return;
    ws.serializeAttachment(null);
    if (!(await this.ctx.storage.get("keys"))) { await this.gone(info.seat, null); return; }
    await this.away(info.seat);
  }

  // The seat has left for good. The host's leaving ends a room that has not started (or has nobody
  // else); in a match the lowest seat still in takes over as the host.
  async gone(seat, ws) {
    if (ws) {
      ws.serializeAttachment(null);
      try { ws.close(1000, "bye"); } catch (e) { /* closed */ }
    }
    const started = await this.ctx.storage.get("keys");
    const host = (await this.ctx.storage.get("host")) || 0;
    const seats = ((await this.ctx.storage.get("seats")) || []).filter((s) => s !== seat);
    if (seat === host && (!started || seats.length === 0)) { await this.end(); return; }
    if (started) await this.ctx.storage.put("seats", seats);
    if (seat === host) {
      const next = Math.min(...seats);
      await this.ctx.storage.put("host", next);
      await this.relay([0, 1, 2, 3].filter((s) => s !== seat), JSON.stringify({ t: "host", seat: next }), "host", started);
    }
    await this.ctx.storage.delete("away" + seat);
    for (const other of this.sockets()) send(other, { t: "gone", seat });
    await this.publish();
  }

  async end() {
    await this.publish(true);
    for (const other of this.ctx.getWebSockets()) {
      if (other.deserializeAttachment()) {
        send(other, { t: "left" });
        other.serializeAttachment(null);
        try { other.close(4000, "left"); } catch (e) { /* closed */ }
      }
    }
    await this.ctx.storage.deleteAll();
  }

  async alarm() {
    const now = Date.now();
    let next = 0;
    for (let seat = 0; seat < SEATS; seat++) {
      const until = await this.ctx.storage.get("away" + seat);
      if (!until) continue;
      if (until <= now) {
        await this.gone(seat, null);
        if (!(await this.ctx.storage.get("keys"))) return;
      } else next = next ? Math.min(next, until) : until;
    }
    if (next) await this.ctx.storage.setAlarm(next);
  }
}

// 빠른 매칭: the rooms that take a newcomer (each room tells this lobby when that changes).
export class Lobby extends DurableObject {
  static STALE = 20 * 60000;

  async fetch(request) {
    const url = new URL(request.url);
    if (url.pathname === "/list") {
      const room = (url.searchParams.get("code") || "").toUpperCase();
      if (CODE.test(room)) {
        if (url.searchParams.get("open") === "1") await this.ctx.storage.put("r:" + room, Date.now());
        else await this.ctx.storage.delete("r:" + room);
      }
      return new Response("ok");
    }
    const pair = new WebSocketPair();
    const [client, server] = Object.values(pair);
    server.accept();
    const now = Date.now();
    let best = null;
    let bestAt = 0;
    for (const [key, at] of await this.ctx.storage.list({ prefix: "r:" })) {
      if (now - at > Lobby.STALE) { await this.ctx.storage.delete(key); continue; }
      if (at > bestAt) { best = key.slice(2); bestAt = at; }
    }
    // The phone closes the socket once it has the answer (a close right here can beat the answer).
    send(server, best ? { t: "room", code: best } : { t: "none" });
    return new Response(null, { status: 101, webSocket: client });
  }
}
