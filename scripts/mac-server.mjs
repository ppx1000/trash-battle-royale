import { spawn, execFileSync } from "node:child_process";
import { mkdirSync, openSync, closeSync, readFileSync, writeFileSync, existsSync } from "node:fs";
import { fileURLToPath } from "node:url";
import path from "node:path";
import net from "node:net";

const root = fileURLToPath(new URL("../", import.meta.url));
const runtime = path.join(root, ".runtime");
const statePath = path.join(runtime, "server.json");
mkdirSync(runtime, { recursive: true });

function isRunning(service) {
  if (!service) return false;
  try {
    const command = execFileSync("/bin/ps", ["-p", String(service.pid), "-o", "command="], { encoding: "utf8" });
    return command.trim() === service.command;
  } catch {
    return false;
  }
}

function startProcess(executable, args, logName) {
  const log = openSync(path.join(runtime, logName), "w");
  const child = spawn(executable, args, {
    detached: true, cwd: root, stdio: ["ignore", log, log]
  });
  closeSync(log);
  child.unref();
  return { pid: child.pid, command: [executable, ...args].join(" ") };
}

function stop(state) {
  for (const service of [state.tunnel, state.gateway, state.awake, state.server]) {
    if (isRunning(service)) process.kill(service.pid, "SIGTERM");
  }
}

async function portAvailable(port) {
  return new Promise(resolve => {
    const probe = net.createServer();
    probe.once("error", () => resolve(false));
    probe.listen(port, "127.0.0.1", () => probe.close(() => resolve(true)));
  });
}

const state = existsSync(statePath) ? JSON.parse(readFileSync(statePath, "utf8")) : {};
if (process.argv[2] === "stop") {
  stop(state);
  writeFileSync(statePath, "{}\n");
  console.log("Spielserver und Tunnel beendet.");
} else {
  if (isRunning(state.server) && isRunning(state.gateway) && isRunning(state.tunnel) && state.playURL) {
    console.log(state.playURL);
    process.exit(0);
  }
  stop(state);
  await new Promise(resolve => setTimeout(resolve, 500));
  if (!await portAvailable(8080) || !await portAvailable(8081)) throw new Error("Port 8080 oder 8081 ist bereits belegt.");
  for (const binary of ["GameServer", "cloudflared"]) {
    if (!existsSync(path.join(runtime, "bin", binary))) {
      throw new Error("Fehlendes Programm: .runtime/bin/" + binary);
    }
  }
  const current = {};
  const save = () => writeFileSync(statePath, JSON.stringify(current, null, 2) + "\n");
  try {
    current.server = startProcess(path.join(runtime, "bin/GameServer"), ["8080"], "server.log");
    save();
    current.awake = startProcess("/usr/bin/caffeinate", ["-i", "-w", String(current.server.pid)], "awake.log");
    save();
    current.gateway = startProcess(process.execPath, [path.join(root, "scripts/mac-game-gateway.mjs")], "gateway.log");
    save();
    current.tunnel = startProcess(path.join(runtime, "bin/cloudflared"), [
      "tunnel", "--no-autoupdate", "--url", "http://127.0.0.1:8081"
    ], "tunnel.log");
    save();
    for (let attempt = 0; attempt < 60; attempt++) {
      await new Promise(resolve => setTimeout(resolve, 500));
      const log = readFileSync(path.join(runtime, "tunnel.log"), "utf8");
      const url = log.match(/https:\/\/[a-z0-9-]+\.trycloudflare\.com/);
      if (url && log.includes("Registered tunnel connection") && isRunning(current.server)) {
        current.serverURL = url[0].replace("https:", "wss:");
        current.playURL = url[0] + "/?server=" + encodeURIComponent(current.serverURL);
        save();
        console.log(current.playURL);
        process.exit(0);
      }
    }
    throw new Error("Tunnel nicht bereit. Siehe .runtime/tunnel.log und .runtime/server.log.");
  } catch (error) {
    stop(current);
    save();
    throw error;
  }
}
