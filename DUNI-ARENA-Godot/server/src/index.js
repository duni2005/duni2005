// DUNI ARENA 멀티 대전 relay.
//   GET /room/<CODE>?create=1  WebSocket: the first player (seat 0, host) creates the room,
//                              the second (seat 1) joins; both then get {"t":"start","seat","seed"}.
//   GET /quick                 WebSocket: two waiting players are paired and each gets
//                              {"t":"matched","code","create"}; they then open /room/<code>.
// A room only relays: every message from one seat goes to the other; a leaver is announced
// to the other seat with {"t":"left"}, a dropped phone may rejoin (Room). The host computes the match.
import { DurableObject } from "cloudflare:workers";

const CODE = /^[A-Z0-9]{4,8}$/;
const ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";

function code(length = 5) {
  const bytes = crypto.getRandomValues(new Uint8Array(length));
  return Array.from(bytes, (b) => ALPHABET[b % ALPHABET.length]).join("");
}

function send(ws, message) {
  try { ws.send(JSON.stringify(message)); } catch (e) { /* already closed */ }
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
  // GRACE ms: the other phone gets {"t":"away"}, messages for the seat are kept, and the phone
  // may rejoin with /room/<CODE>?seat=N&key=K (the key from "start"). It then gets
  // {"t":"resumed"} and the kept messages; the other gets {"t":"back"}. A seat not back in time,
  // or one that says {"t":"bye"}, has left.
  static GRACE = 60000;

  seated(seat) {
    return this.ctx.getWebSockets().find((ws) => ws.deserializeAttachment()?.seat === seat);
  }

  async fetch(request) {
    const params = new URL(request.url).searchParams;
    const create = params.get("create") === "1";
    const pair = new WebSocketPair();
    const [client, server] = Object.values(pair);
    this.ctx.acceptWebSocket(server);
    if (params.has("seat")) {
      await this.rejoin(server, Number(params.get("seat")), params.get("key") || "");
      return new Response(null, { status: 101, webSocket: client });
    }
    const open = this.ctx.getWebSockets().filter((ws) => ws !== server && ws.deserializeAttachment());
    const started = await this.ctx.storage.get("keys");
    if (open.length >= 2 || (started && !create)) {
      send(server, { t: "error", code: "full" });
      server.close(4001, "full");
    } else if (open.length === 0 && !create) {
      send(server, { t: "error", code: "no_room" });
      server.close(4004, "no_room");
    } else if (open.length === 1 && create) {
      send(server, { t: "error", code: "taken" });
      server.close(4009, "taken");
    } else {
      if (open.length === 0) await this.ctx.storage.deleteAll();
      const seat = open.length;
      server.serializeAttachment({ seat });
      if (seat === 1) {
        const seed = crypto.getRandomValues(new Uint32Array(1))[0];
        const keys = [code(12), code(12)];
        await this.ctx.storage.put("keys", keys);
        for (const ws of this.ctx.getWebSockets()) {
          const info = ws.deserializeAttachment();
          if (info) send(ws, { t: "start", seat: info.seat, seed, key: keys[info.seat] });
        }
      } else {
        send(server, { t: "waiting" });
      }
    }
    return new Response(null, { status: 101, webSocket: client });
  }

  async rejoin(server, seat, key) {
    const keys = await this.ctx.storage.get("keys");
    if (!keys || (seat !== 0 && seat !== 1) || keys[seat] !== key) {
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
    for (const message of kept.values()) {
      try { server.send(message); } catch (e) { /* closed */ }
    }
    await this.ctx.storage.delete([...kept.keys()]);
    const other = this.seated(1 - seat);
    if (other) send(other, { t: "back" });
    else await this.away(1 - seat, server);
  }

  // The seat's phone is gone for now: tell the other one and wait GRACE for it.
  async away(seat, other) {
    if (!(await this.ctx.storage.get("away" + seat))) await this.ctx.storage.put("away" + seat, Date.now() + Room.GRACE);
    if (other) send(other, { t: "away" });
    await this.ctx.storage.setAlarm(Date.now() + Room.GRACE);
  }

  async webSocketMessage(ws, message) {
    const from = ws.deserializeAttachment();
    if (!from) return;
    let type = "";
    try { type = JSON.parse(message).t || ""; } catch (e) { /* not JSON */ }
    if (type === "bye") { await this.leave(ws); return; }
    // The phones' heartbeat: answered here, so a phone hears the server even while the other is away.
    if (type === "ping") { send(ws, { t: "pong" }); return; }
    const other = this.seated(1 - from.seat);
    if (other) {
      try { other.send(message); return; } catch (e) { /* closed */ }
    }
    if (type !== "tick" && type !== "ping" && (await this.ctx.storage.get("keys"))) {
      const n = ((await this.ctx.storage.get("qn" + (1 - from.seat))) || 0) + 1;
      await this.ctx.storage.put({ ["qn" + (1 - from.seat)]: n, ["q" + (1 - from.seat) + ":" + String(n).padStart(8, "0")]: message });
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
    if (!(await this.ctx.storage.get("keys"))) { await this.end(); return; }
    await this.away(info.seat, this.seated(1 - info.seat));
  }

  // The seat has left for good: the other phone has won.
  async leave(ws) {
    ws.serializeAttachment(null);
    try { ws.close(1000, "bye"); } catch (e) { /* closed */ }
    await this.end();
  }

  async end() {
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
    for (const seat of [0, 1]) {
      const until = await this.ctx.storage.get("away" + seat);
      if (!until) continue;
      if (until <= now) { await this.end(); return; }
      next = Math.max(next, until);
    }
    if (next) await this.ctx.storage.setAlarm(next);
  }
}

export class Lobby extends DurableObject {
  async fetch(request) {
    const pair = new WebSocketPair();
    const [client, server] = Object.values(pair);
    this.ctx.acceptWebSocket(server);
    const waiting = this.ctx.getWebSockets().filter((ws) => ws !== server && ws.deserializeAttachment());
    if (waiting.length > 0) {
      const room = code(6);
      send(waiting[0], { t: "matched", code: room, create: true });
      send(server, { t: "matched", code: room, create: false });
      // Each phone closes its lobby socket when it opens the room.
      waiting[0].serializeAttachment(null);
    } else {
      server.serializeAttachment({ waiting: true });
      send(server, { t: "waiting" });
    }
    return new Response(null, { status: 101, webSocket: client });
  }

  async webSocketMessage(ws, message) {}
  async webSocketClose(ws) { ws.serializeAttachment(null); }
  async webSocketError(ws) { ws.serializeAttachment(null); }
}
