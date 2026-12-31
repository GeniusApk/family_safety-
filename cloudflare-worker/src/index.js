export default {
  async fetch(request, env) {
    const url = new URL(request.url);

    if (url.pathname !== "/turn-credentials") {
      return new Response("Not found", { status: 404 });
    }

    // Internal testing only: simple shared test token.
    // Before public launch, replace with Firebase ID token verification.
    if (request.headers.get("x-test-token") !== env.TEST_TOKEN) {
      return new Response("Unauthorized", { status: 401 });
    }

    const response = await fetch(
      `https://rtc.live.cloudflare.com/v1/turn/keys/${env.TURN_KEY_ID}/credentials/generate-ice-servers`,
      {
        method: "POST",
        headers: {
          Authorization: `Bearer ${env.TURN_KEY_API_TOKEN}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify({ ttl: 3600 }),
      }
    );

    if (!response.ok) {
      return new Response("Failed to generate TURN credentials", { status: 502 });
    }

    // Response shape: { iceServers: [...] } — ready for RTCPeerConnection.
    return Response.json(await response.json());
  },
};
