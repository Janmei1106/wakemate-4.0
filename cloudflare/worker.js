const API_ORIGIN = "https://wakemate-api-4-0-qtgs.onrender.com";

const API_PREFIXES = [
  "/login",
  "/auth",
  "/users",
  "/calculate",
  "/recommendations",
  "/questionnaire_links",
  "/line",
  "/feedback",
];

function isApi(pathname) {
  return API_PREFIXES.some(
    (prefix) => pathname === prefix || pathname.startsWith(`${prefix}/`) || pathname.startsWith(prefix),
  );
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (!isApi(url.pathname)) {
      return env.ASSETS.fetch(request);
    }

    const headers = new Headers(request.headers);
    // The existing API only allows localhost browser origins. A Worker fetch
    // has no browser origin, so the backend accepts it.
    headers.delete("origin");
    headers.delete("referer");
    headers.delete("host");

    const upstream = new Request(`${API_ORIGIN}${url.pathname}${url.search}`, {
      method: request.method,
      headers,
      body: request.method === "GET" || request.method === "HEAD" ? undefined : request.body,
      redirect: "manual",
    });
    return fetch(upstream);
  },

  async scheduled(event, env, ctx) {
    const secret = env.LINE_CRON_SECRET;
    if (!secret) return;
    ctx.waitUntil(
      fetch(`${API_ORIGIN}/line/internal/dispatch`, {
        method: "POST",
        headers: { "x-wakemate-line-cron": secret },
      }),
    );
  },
};
