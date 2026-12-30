const API_ORIGIN = "https://br-crimson-mouse-bssbegbr-jodxshopapi.compute.c-7.ap-southeast-1.aws.neon.tech";
const DATA_API_BASE = "https://ep-floral-dust-bsjk00et.apirest.c-7.ap-southeast-1.aws.neon.tech/neondb/rest/v1";

const ALLOWED_ORIGINS = new Set([
  "https://jod-x-shop.mojumdershahin040.workers.dev"
]);

function securityHeaders(headers = new Headers()) {
  headers.set("X-Content-Type-Options", "nosniff");
  headers.set("X-Frame-Options", "DENY");
  headers.set("Referrer-Policy", "strict-origin-when-cross-origin");
  headers.set("Permissions-Policy", "camera=(), microphone=(), geolocation=()");
  headers.set("Strict-Transport-Security", "max-age=31536000");
  return headers;
}

function corsHeaders(origin) {
  const headers = securityHeaders(new Headers({
    "Access-Control-Allow-Methods": "GET,POST,PUT,PATCH,DELETE,OPTIONS",
    "Access-Control-Allow-Headers": "Authorization,Content-Type,Accept,Prefer,Range",
    "Access-Control-Expose-Headers": "Content-Range,Content-Location",
    "Access-Control-Max-Age": "86400",
    "Vary": "Origin"
  }));
  if (ALLOWED_ORIGINS.has(origin)) headers.set("Access-Control-Allow-Origin", origin);
  return headers;
}

async function proxy(request, target, cors) {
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
    for (const [key, value] of cors) responseHeaders.set(key, value);
    responseHeaders.set("Cache-Control", "no-store");
    return new Response(response.body, {
      status: response.status,
      statusText: response.statusText,
      headers: responseHeaders
    });
  } catch {
    return Response.json({ error: "backend_unavailable" }, { status: 502, headers: cors });
  }
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    const origin = request.headers.get("Origin") || "";
    const cors = corsHeaders(origin);

    if (request.method === "OPTIONS") {
      if (origin && !ALLOWED_ORIGINS.has(origin)) {
        return new Response("Origin not allowed", { status: 403, headers: securityHeaders() });
      }
      return new Response(null, { status: 204, headers: cors });
    }

    if (origin && !ALLOWED_ORIGINS.has(origin)) {
      return Response.json({ error: "origin_not_allowed" }, { status: 403, headers: cors });
    }

    if (url.pathname === "/health") {
      return Response.json({
        ok: true,
        service: "jod-x-shop-edge",
        backend: "neon",
        dataApi: "enabled",
        timestamp: new Date().toISOString()
      }, {
        headers: {
          ...Object.fromEntries(cors),
          "Cache-Control": "no-store"
        }
      });
    }

    // Authenticated PostgREST-compatible Neon Data API.
    if (url.pathname === "/api/db" || url.pathname.startsWith("/api/db/")) {
      const suffix = url.pathname.slice("/api/db".length) || "/";
      const target = new URL(DATA_API_BASE + suffix + url.search);
      return proxy(request, target, cors);
    }

    // Neon Function routes remain available for server-side business logic.
    if (url.pathname === "/api" || url.pathname.startsWith("/api/")) {
      const suffix = url.pathname === "/api" ? "/" : url.pathname.slice(4);
      const target = new URL(API_ORIGIN + suffix + url.search);
      return proxy(request, target, cors);
    }

    const assetResponse = await env.ASSETS.fetch(request);
    const assetHeaders = securityHeaders(new Headers(assetResponse.headers));
    return new Response(assetResponse.body, {
      status: assetResponse.status,
      statusText: assetResponse.statusText,
      headers: assetHeaders
    });
  }
};
