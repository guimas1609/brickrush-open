const largeFiles = new Map([
  ["/index.pck", "application/octet-stream"],
  ["/index.wasm", "application/wasm"],
]);

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    const path = url.pathname;
    const contentType = largeFiles.get(path);
    if (!contentType) return env.ASSETS.fetch(request);
    if (request.method !== "GET" && request.method !== "HEAD") {
      return new Response("Method not allowed", { status: 405, headers: { Allow: "GET, HEAD" } });
    }
    const object = await env.GAME_FILES.get(path.slice(1));
    if (!object) return new Response("Arquivo do jogo indisponível", { status: 404 });
    const headers = new Headers();
    object.writeHttpMetadata(headers);
    headers.set("Content-Type", contentType);
    headers.set("Content-Length", String(object.size));
    headers.set("ETag", object.httpEtag);
    headers.set("Cache-Control", "no-cache");
    return new Response(request.method === "HEAD" ? null : object.body, { headers });
  },
};
