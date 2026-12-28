const API_ORIGIN = "https://br-crimson-mouse-bssbegbr-jodxshopapi.compute.c-7.ap-southeast-1.aws.neon.tech";

const ALLOWED_ORIGINS = new Set([
  "https://jod-x-shop.mojumdershahin040.workers.dev",
  "https://jod682.github.io",
  "https://jodxshop.netlify.app"
]);

function corsHeaders(origin) {
  const headers = new Headers({
    "Access-Control-Allow-Methods": "GET,POST,PUT,PATCH,DELETE,OPTIONS",
    "Access-Control-Allow-Headers": "Authorization,Content-Type,Accept",
    "Access-Control-Max-Age": "86400",
    "Vary": "Origin"
  });

  if (ALLOWED_ORIGINS.has(origin)) {
    headers.set("Access-Control-Allow-Origin", origin);
  }
  return headers;
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    const origin = request.headers.get("Origin") || "";
    const headers = corsHeaders(origin);

    if (request.method === "OPTIONS") {
      if (origin && !ALLOWED_ORIGINS.has(origin)) {
        return new Response("Origin not allowed", { status: 403 });
      }
      return new Response(null, { status: 204, headers });
    }

    if (url.pathname === "/health") {
      return Response.json({
        ok: true,
        service: "jod-x-shop-edge",
        backend: "neon-function",
        timestamp: new Date().toISOString()
      }, {
        headers: {
          ...Object.fromEntries(headers),
          "Cache-Control": "no-store"
        }
      });
    }

    if (url.pathname === "/api" || url.pathname.startsWith("/api/")) {
      if (origin && !ALLOWED_ORIGINS.has(origin)) {
        return Response.json(
          { error: "origin_not_allowed" },
          { status: 403, headers }
        );
      }

      const apiPath = url.pathname === "/api" ? "/" : url.pathname.slice(4);
      const target = new URL(apiPath + url.search, API_ORIGIN);
      const upstreamHeaders = new Headers(request.headers);
      upstreamHeaders.delete("Host");
      upstreamHeaders.delete("Content-Length");
      upstreamHeaders.delete("Origin");

      try {
        const response = await fetch(target, {
          method: request.method,
          headers: upstreamHeaders,
          body: ["GET", "HEAD"].includes(request.method) ? undefined : request.body,
          redirect: "manual"
        });

        const responseHeaders = new Headers(response.headers);
        for (const [key, value] of headers) {
          responseHeaders.set(key, value);
        }
        responseHeaders.set("Cache-Control", "no-store");

        return new Response(response.body, {
          status: response.status,
          statusText: response.statusText,
          headers: responseHeaders
        });
      } catch {
        return Response.json(
          { error: "backend_unavailable" },
          { status: 502, headers }
        );
      }
    }

    return env.ASSETS.fetch(request);
  }
};
