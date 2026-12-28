// Xs and Os server. It does two jobs:
//   1. Sends the game to the browser (everything in the public folder).
//   2. Pairs two players by room code and passes messages between them.
// The game itself runs on the players' computers.

const http = require("http");
const fs = require("fs");
const path = require("path");
const { WebSocketServer } = require("ws");

const PORT = process.env.PORT || 10000;
const PUBLIC = path.join(__dirname, "public");
const MAX_ROOMS = 200;
const MAX_MESSAGE = 64 * 1024;
const LETTERS = "ABCDEFGHJKLMNPQRSTUVWXYZ"; // no I or O, which look like numbers
const TYPES = {
  ".html": "text/html; charset=utf-8",
  ".js": "text/javascript; charset=utf-8",
  ".wasm": "application/wasm",
  ".png": "image/png",
  ".ico": "image/x-icon",
};

// ---------------------------------------------------------------- web page

const server = http.createServer((req, res) => {
  if (req.method !== "GET" && req.method !== "HEAD") {
    res.writeHead(405).end();
    return;
  }
  let name;
  try {
    name = decodeURIComponent(req.url.split("?")[0]);
  } catch {
    res.writeHead(400).end();
    return;
  }
  if (name === "/health") {
    res.writeHead(200, { "Content-Type": "text/plain" }).end("ok");
    return;
  }
  if (name === "/") name = "/index.html";
  const file = path.normalize(path.join(PUBLIC, name));
  if (!file.startsWith(PUBLIC + path.sep)) {
    res.writeHead(404).end();
    return;
  }
  // Big files are stored compressed (index.wasm.gz), which also keeps them small enough for GitHub.
  fs.stat(file + ".gz", (noZip, zip) => {
    const packed = !noZip && zip.isFile();
    const real = packed ? file + ".gz" : file;
    fs.stat(real, (err, info) => {
      if (err || !info.isFile()) {
        res.writeHead(404, { "Content-Type": "text/plain" }).end("Not found");
        return;
      }
      const tag = `"${info.size}-${Math.round(info.mtimeMs)}"`;
      const head = {
        "Content-Type": TYPES[path.extname(file)] || "application/octet-stream",
        "Cache-Control": "no-cache", // always check for a newer version
        ETag: tag,
      };
      if (req.headers["if-none-match"] === tag) {
        res.writeHead(304, head).end();
        return;
      }
      if (packed) head["Content-Encoding"] = "gzip";
      head["Content-Length"] = info.size;
      res.writeHead(200, head);
      if (req.method === "HEAD") res.end();
      else fs.createReadStream(real).on("error", () => res.destroy()).pipe(res);
    });
  });
});

// ---------------------------------------------------------------- rooms

const rooms = new Map(); // code -> { host, guest }
const wss = new WebSocketServer({ server, path: "/play", maxPayload: MAX_MESSAGE });

const tell = (socket, message) => {
  if (socket && socket.readyState === 1) socket.send(JSON.stringify(message));
};

function newCode() {
  for (;;) {
    let code = "";
    for (let i = 0; i < 4; i++) code += LETTERS[Math.floor(Math.random() * LETTERS.length)];
    if (!rooms.has(code)) return code;
  }
}

function leave(socket) {
  const room = rooms.get(socket.room);
  socket.room = null;
  if (!room) return;
  const other = room.host === socket ? room.guest : room.host;
  rooms.delete(room.code);
  if (other) {
    other.room = null;
    tell(other, { t: "left" });
  }
}

wss.on("connection", (socket) => {
  socket.alive = true;
  socket.room = null;
  socket._socket.setNoDelay(true);
  socket.on("pong", () => (socket.alive = true));
  socket.on("error", () => {});
  socket.on("close", () => leave(socket));
  socket.on("message", (data, binary) => {
    socket.alive = true;
    // Binary messages are the game talking to the other player. Pass them straight on.
    if (binary) {
      const room = rooms.get(socket.room);
      const other = room && (room.host === socket ? room.guest : room.host);
      if (other && other.readyState === 1) other.send(data, { binary: true });
      return;
    }
    let m;
    try {
      m = JSON.parse(data.toString());
    } catch {
      return;
    }
    if (!m || typeof m !== "object") return;
    if (m.t === "create") {
      leave(socket);
      if (rooms.size >= MAX_ROOMS) return tell(socket, { t: "error", why: "Server is full" });
      const code = newCode();
      rooms.set(code, { code, host: socket, guest: null });
      socket.room = code;
      tell(socket, { t: "room", code });
    } else if (m.t === "join") {
      leave(socket);
      const code = String(m.code || "").toUpperCase();
      const room = rooms.get(code);
      if (!room) return tell(socket, { t: "error", why: "No room with that code" });
      if (room.guest) return tell(socket, { t: "error", why: "That room is full" });
      room.guest = socket;
      socket.room = code;
      tell(room.host, { t: "paired", host: true });
      tell(room.guest, { t: "paired", host: false });
    }
  });
});

// Drop anyone whose connection has died without saying so.
setInterval(() => {
  for (const socket of wss.clients) {
    if (!socket.alive) {
      socket.terminate();
      continue;
    }
    socket.alive = false;
    socket.ping();
  }
}, 20000);

server.listen(PORT, () => console.log(`Xs and Os is running on port ${PORT}`));
