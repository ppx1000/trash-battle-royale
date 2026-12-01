"use strict";

const byId = id => document.getElementById(id);
const canvas = byId("arena");
const ctx = canvas.getContext("2d");
const server = byId("server");
const picker = byId("world");
const status = byId("status");
const connectButton = byId("connect").querySelector("button");
const loopback = ["localhost", "127.0.0.1", "[::1]"];
server.value = new URLSearchParams(location.search).get("server") ||
  (location.protocol === "file:" || loopback.includes(location.hostname) ? "ws://127.0.0.1:8080" : "");

const profile = {
  id: crypto.randomUUID(), name: "Browser", colorHex: "#d7ef64", skin: "classicArrow",
  preferredControl: "auto", volume: 0.8, hapticsEnabled: false,
  stats: { roundsPlayed: 0, wins: 0, eliminations: 0, longestSurvival: 0, coinsCollected: 0 },
  wallet: { balance: 0 }, premium: { isActive: false, monthlyPricePlaceholder: "" },
  progression: { level: 1, xp: 0 }, skinInventory: { unlockedSkinIDs: [] },
  selectedCosmeticSkinID: "classic_green", rewardLedger: { rewardedMatchIDs: [] },
  editorCustomization: {
    lid: "Metall", body: "Standard", wheels: "Gummi", sticker: "Recycling",
    glowEffect: "Kein Leuchten", particleEffect: "Keine"
  },
  savedWorkshopDesigns: [], processedStoreTransactionIDs: []
};

let socket, snapshot, worldID, playerID, target, contact;
let worlds = [];
let sequence = 0;
let scale = 1;
const phaseNames = { waiting: "Lobby", countdown: "Startet gleich", running: "Läuft", finished: "Runde beendet" };

function send(type, payload = {}) {
  if (socket?.readyState === WebSocket.OPEN) {
    socket.send(JSON.stringify({ type, payload: { version: 1, ...payload } }));
  }
}

function showLobby() {
  snapshot = worldID = target = contact = undefined;
  byId("connect").hidden = false;
  byId("leave").hidden = byId("dash").hidden = true;
  byId("join").disabled = false;
}

function updateCodeField() {
  byId("code-label").hidden = worlds.find(world => world.id === picker.value)?.isPublic !== false;
  byId("code").value = "";
}

function receive({ type, payload }) {
  if (type === "connectResponse") {
    if (payload.version !== 1) {
      socket.close(1000, "Incompatible protocol");
      status.textContent = "Server-Version wird nicht unterstützt.";
      return;
    }
    playerID = payload.playerID.toLowerCase();
    worlds = payload.worlds;
    picker.replaceChildren(...worlds.map(world => new Option(world.name, world.id)));
    byId("worlds").hidden = worlds.length === 0;
    updateCodeField();
    status.textContent = worlds.length ? "Verbunden" : "Keine Welten verfügbar";
  } else if (type === "worldSnapshot" && payload.worldID === worldID &&
      payload.players.some(player => player.id.toLowerCase() === playerID)) {
    snapshot = payload;
    byId("connect").hidden = true;
    byId("leave").hidden = byId("dash").hidden = false;
    const world = worlds.find(world => world.id === worldID);
    const count = payload.players.filter(player => player.status === "alive" || player.status === "lobby").length;
    const winner = payload.players.find(player => player.id === payload.winnerID);
    status.textContent = [world?.name, phaseNames[payload.phase], winner ? "Gewinner: " + winner.name : count + " im Spiel"].filter(Boolean).join(" · ");
  } else if (type === "error") {
    showLobby();
    status.textContent = payload.message;
  }
}

byId("connect").addEventListener("submit", event => {
  event.preventDefault();
  let url;
  try {
    url = new URL(server.value.trim());
    if (url.username || url.password || url.hash ||
        (url.protocol !== "wss:" && !(url.protocol === "ws:" && loopback.includes(url.hostname)))) throw new Error();
  } catch {
    status.textContent = "Bitte eine gültige wss://-Adresse eingeben.";
    return;
  }
  socket?.close();
  showLobby();
  byId("worlds").hidden = true;
  connectButton.disabled = true;
  status.textContent = "Verbindung wird aufgebaut …";
  const connection = new WebSocket(url);
  socket = connection;
  const timeout = setTimeout(() => {
    if (socket === connection && !playerID) connection.close();
  }, 8000);
  playerID = undefined;
  connection.addEventListener("open", () => {
    if (socket === connection) send("connectRequest", { profile });
  });
  connection.addEventListener("message", event => {
    if (socket === connection) receive(JSON.parse(event.data));
  });
  connection.addEventListener("close", event => {
    clearTimeout(timeout);
    if (socket !== connection) return;
    showLobby();
    byId("worlds").hidden = true;
    connectButton.disabled = false;
    if (event.reason !== "Incompatible protocol") {
      status.textContent = playerID ? "Verbindung getrennt" : "Spielserver nicht erreichbar";
    }
  });
});

picker.addEventListener("change", updateCodeField);
byId("join").addEventListener("click", () => {
  if (!picker.value) return;
  worldID = picker.value;
  byId("join").disabled = true;
  status.textContent = "Welt wird betreten …";
  send("joinWorldRequest", { worldID, code: byId("code").value || null });
});
byId("leave").addEventListener("click", () => {
  send("leaveWorldRequest");
  showLobby();
  status.textContent = "Verbunden";
});

function input(wantsDash = false) {
  if (snapshot) send("playerInput", { sequence: ++sequence, target: target || null, moveDirection: { x: 0, y: 0 }, wantsDash });
}

function aim(event) {
  if (!snapshot) return;
  const rect = canvas.getBoundingClientRect();
  target = { x: (event.clientX - rect.left - rect.width / 2) / scale,
    y: (rect.top + rect.height / 2 - event.clientY) / scale };
}
canvas.addEventListener("pointermove", event => {
  if (event.pointerType === "mouse" || event.pointerId === contact) aim(event);
});
canvas.addEventListener("pointerdown", event => {
  if (!snapshot || contact !== undefined) return;
  if (event.pointerType !== "mouse") {
    contact = event.pointerId;
    canvas.setPointerCapture(contact);
  }
  aim(event);
  input(event.pointerType === "mouse");
});
function release(event) {
  if (event.pointerId === contact) {
    contact = target = undefined;
    input();
  }
}
canvas.addEventListener("pointerup", release);
canvas.addEventListener("pointercancel", release);
canvas.addEventListener("lostpointercapture", release);
canvas.addEventListener("pointerleave", event => {
  if (event.pointerType === "mouse") {
    target = undefined;
    input();
  }
});
byId("dash").addEventListener("click", () => input(true));
window.addEventListener("keydown", event => {
  if (snapshot && event.code === "Space" && !event.repeat && event.target === document.body) {
    event.preventDefault();
    input(true);
  }
});
window.addEventListener("blur", () => { target = contact = undefined; input(); });
setInterval(() => { if (target) input(); }, 1000 / 30);

function circle(x, y, radius, fill, stroke) {
  ctx.beginPath();
  ctx.arc(x, y, radius, 0, Math.PI * 2);
  ctx.fillStyle = fill;
  ctx.fill();
  ctx.strokeStyle = stroke;
  ctx.stroke();
}

function draw() {
  requestAnimationFrame(draw);
  const { clientWidth: width, clientHeight: height } = canvas;
  if (!width || !height) return;
  const dpr = Math.min(devicePixelRatio, 2);
  if (canvas.width !== Math.round(width * dpr) || canvas.height !== Math.round(height * dpr)) {
    canvas.width = Math.round(width * dpr);
    canvas.height = Math.round(height * dpr);
  }
  ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
  ctx.clearRect(0, 0, width, height);
  ctx.fillStyle = "#26342b";
  for (let x = 14; x < width; x += 24) {
    for (let y = 14; y < height; y += 24) ctx.fillRect(x, y, 2, 2);
  }
  scale = Math.min(width, height) * 0.42 / (snapshot?.arenaRadius || 520);
  ctx.translate(width / 2, height / 2);
  const radius = (snapshot?.arenaRadius || 520) * scale;
  ctx.lineWidth = 2;
  circle(0, 0, radius, "#202e25", "#54705d");
  if (!snapshot) return;
  if (worlds.find(world => world.id === worldID)?.kind === "movingIslands") {
    const time = snapshot.serverTime;
    [[-180, 0, 170], [180, 0, 170], [0, 210, 150]].forEach(([x, y, r], i) => {
      const t = time * 0.35 + i;
      const running = snapshot.phase === "running";
      circle((x + (running ? Math.cos(t) * 42 : 0)) * scale,
        -(y + (running ? Math.sin(t * 0.7) * 36 : 0)) * scale, r * scale, "#304637", "#88b297");
    });
  }
  for (const player of snapshot.players) {
    if (player.status !== "alive" && player.status !== "lobby") continue;
    const x = player.position.x * scale;
    const y = -player.position.y * scale;
    const r = Math.max(5, player.radius * scale);
    const own = player.id.toLowerCase() === playerID;
    ctx.fillStyle = own ? "#d7ef64" : /^#[a-f0-9]{6}$/i.test(player.colorHex) ? player.colorHex : "#8fa899";
    ctx.fillRect(x - r * 0.72, y - r * 0.52, r * 1.44, r * 1.4);
    ctx.fillRect(x - r, y - r * 0.85, r * 2, r * 0.27);
    ctx.fillRect(x - r * 0.29, y - r * 1.13, r * 0.58, r * 0.27);
    ctx.fillStyle = "#edf2e8";
    ctx.font = "600 12px system-ui";
    ctx.textAlign = "center";
    ctx.fillText(own ? "Du" : player.name, x, y - r - 6, 108);
  }
}

requestAnimationFrame(draw);
