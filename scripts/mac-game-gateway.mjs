import http from "node:http";
import net from "node:net";
import { readFile } from "node:fs/promises";

const assets = new Map([
  ["/", ["index.html", "text/html; charset=utf-8"]],
  ["/game.js", ["game.js", "text/javascript; charset=utf-8"]],
  ["/style.css", ["style.css", "text/css; charset=utf-8"]]
]);
const gateway = http.createServer(async (request, response) => {
  const asset = assets.get(new URL(request.url, "http://localhost").pathname);
  if (!asset || !["GET", "HEAD"].includes(request.method)) {
    response.writeHead(404).end();
    return;
  }
  try {
    const data = await readFile(new URL("../sites/trash-battle-royale/dist/" + asset[0], import.meta.url));
    response.writeHead(200, {
      "Content-Type": asset[1], "Content-Length": data.length,
      "Cache-Control": "no-store", "X-Content-Type-Options": "nosniff"
    });
    response.end(request.method === "HEAD" ? undefined : data);
  } catch {
    response.writeHead(500).end();
  }
});
gateway.on("upgrade", (request, socket, head) => {
  const upstream = net.connect(8080, "127.0.0.1", () => {
    const headers = request.rawHeaders;
    let handshake = "GET / HTTP/1.1\r\n";
    for (let i = 0; i < headers.length; i += 2) {
      handshake += headers[i] + ": " + headers[i + 1] + "\r\n";
    }
    upstream.write(handshake + "\r\n");
    if (head.length) upstream.write(head);
    socket.pipe(upstream).pipe(socket);
  });
  socket.on("error", () => upstream.destroy());
  upstream.on("error", () => socket.destroy());
  socket.on("close", () => upstream.destroy());
  upstream.on("close", () => socket.destroy());
});
gateway.listen(8081, "127.0.0.1");
