# Cloudflare TURN Setup — Internal Testing

For live video/audio between parent and child apps on different networks (mobile data vs Wi-Fi).

## Step 1: Create a TURN key in Cloudflare

1. Open Cloudflare Dashboard.
2. Go to **Realtime → TURN Server**.
3. Create a TURN key, name it `family-safety-test`.
4. Save the key ID (`uid`) and secret immediately — the secret is shown only once.

Never paste the secret in chat, GitHub, or inside the Android/Flutter app. It lives only on the server.

## Step 2: Create a small Cloudflare Worker for credentials

The apps must never receive the TURN key. Instead, a Worker generates short-lived credentials per session.

`src/index.js`:

```js
export default {
  async fetch(request, env) {
    const url = new URL(request.url);

    if (url.pathname !== "/turn-credentials") {
      return new Response("Not found", { status: 404 });
    }

    // Internal testing only: simple shared test token.
    // Before public launch, replace this with Firebase ID token verification.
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
```

TTL is 3600 seconds (1 hour), enough for a testing session. Cloudflare allows 60 seconds to 48 hours.

## Step 3: Store secrets in the Worker

Run these in your terminal. Wrangler will ask you to paste each value securely:

```bash
npx wrangler secret put TURN_KEY_ID
npx wrangler secret put TURN_KEY_API_TOKEN
npx wrangler secret put TEST_TOKEN
npx wrangler deploy
```

`TEST_TOKEN` is any long random string you invent for internal testing. The app sends it as the `x-test-token` header. This is acceptable only for internal testing; public launch needs real user authentication.

## Step 4: Use iceServers in the app

Parent app (Flutter / flutter_webrtc) and child app (Kotlin / org.webrtc) both do the same thing:

1. Call `GET https://your-worker.workers.dev/turn-credentials` with the test token header.
2. Parse the `iceServers` array from the JSON response.
3. Pass it into the peer connection configuration.

Flutter sketch:

```dart
final response = await http.get(
  Uri.parse('https://your-worker.workers.dev/turn-credentials'),
  headers: {'x-test-token': testToken},
);
final iceServers = jsonDecode(response.body)['iceServers'];

final pc = await createPeerConnection({
  'iceServers': iceServers,
  'sdpSemantics': 'unified-plan',
});
```

Kotlin sketch:

```kotlin
val iceServers = mutableListOf<PeerConnection.IceServer>()
// Parse each entry from the JSON response:
iceServers.add(
    PeerConnection.IceServer.builder(urls)
        .setUsername(username)
        .setPassword(credential)
        .createIceServer()
)
val config = PeerConnection.RTCConfiguration(iceServers)
```

## Step 5: Signaling through Firestore

- `sessions/{sessionId}` — status, createdBy, childId, createdAt, expiresAt
- `sessions/{sessionId}/offer` — SDP offer from parent
- `sessions/{sessionId}/answer` — SDP answer from child
- `sessions/{sessionId}/callerCandidates/{id}` — parent ICE candidates
- `sessions/{sessionId}/calleeCandidates/{id}` — child ICE candidates

Flow: parent creates session → FCM wakes child app → child shows visible incoming check-in → child accepts → SDP/ICE exchange → media flows peer-to-peer, or through Cloudflare TURN when NAT blocks direct connection.

## Testing checklist

- [ ] Same Wi-Fi: call connects, no TURN traffic expected
- [ ] Parent on Wi-Fi, child on mobile data: call connects
- [ ] Both on mobile data (different SIMs): call connects via TURN
- [ ] Force relay test: set `iceTransportPolicy: relay` temporarily to prove TURN works
- [ ] Session auto-stops at time limit
- [ ] Camera/mic indicators visible on child phone during session
- [ ] Wrong test token returns 401
- [ ] Expired credentials fail and app fetches fresh ones

## Cost reminder

Cloudflare TURN includes the first 1,000 GB/month free, then $0.05/GB egress. Internal testing at 480p–720p will stay far below the free limit. Cap video bitrate at 0.8–1.5 Mbps and never record by default.
