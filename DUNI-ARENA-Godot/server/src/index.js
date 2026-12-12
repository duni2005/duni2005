// DUNI ARENA 멀티 대전 relay.
//   GET /room/<CODE>?create=1  WebSocket: the first player (seat 0, host) creates the room,
//                              the second (seat 1) joins; both then get {"t":"start","seat","seed"}.
//   GET /quick                 WebSocket: two waiting players are paired and each gets
//                              {"t":"matched","code","create"}; they then open /room/<code>.
// A room only relays: every message from one seat goes to the other; a leaver is announced
// to the other seat with {"t":"left"}. The host computes the match.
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
  async fetch(request) {
    const create = new URL(request.url).searchParams.get("create") === "1";
    const open = this.ctx.getWebSockets().filter((ws) => ws.deserializeAttachment());
    const pair = new WebSocketPair();
    const [client, server] = Object.values(pair);
    this.ctx.acceptWebSocket(server);
    if (open.length >= 2) {
      send(server, { t: "error", code: "full" });
      server.close(4001, "full");
    } else if (open.length === 0 && !create) {
      send(server, { t: "error", code: "no_room" });
      server.close(4004, "no_room");
    } else if (open.length === 1 && create) {
      send(server, { t: "error", code: "taken" });
      server.close(4009, "taken");
    } else {
      const seat = open.length;
      server.serializeAttachment({ seat });
      if (seat === 1) {
        const seed = crypto.getRandomValues(new Uint32Array(1))[0];
        for (const ws of this.ctx.getWebSockets()) {
          const info = ws.deserializeAttachment();
          if (info) send(ws, { t: "start", seat: info.seat, seed });
        }
      } else {
        send(server, { t: "waiting" });
      }
    }
    return new Response(null, { status: 101, webSocket: client });
  }

  async webSocketMessage(ws, message) {
    const from = ws.deserializeAttachment();
    if (!from) return;
    for (const other of this.ctx.getWebSockets()) {
      const info = other.deserializeAttachment();
      if (other !== ws && info) {
        try { other.send(message); } catch (e) { /* closed */ }
      }
    }
  }

  async webSocketClose(ws) { this.leave(ws); }
  async webSocketError(ws) { this.leave(ws); }

  leave(ws) {
    if (!ws.deserializeAttachment()) return;
    ws.serializeAttachment(null);
    for (const other of this.ctx.getWebSockets()) {
      if (other !== ws && other.deserializeAttachment()) {
        send(other, { t: "left" });
        other.close(4000, "left");
      }
    }
    try { ws.close(1000, "bye"); } catch (e) { /* closed */ }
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
