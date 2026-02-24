import { serve } from "https://deno.land/std@0.224.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { SignJWT } from "npm:jose@5.9.6";

serve(async (req) => {
  try {
    const authHeader = req.headers.get("Authorization") || "";
    const jwt = authHeader.replace("Bearer ", "").trim();
    if (!jwt) {
      return new Response(JSON.stringify({ error: "Missing auth" }), { status: 401 });
    }

    const { roomName } = await req.json();
    if (!roomName) {
      return new Response(JSON.stringify({ error: "roomName required" }), { status: 400 });
    }

    const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
    const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
    const client = createClient(supabaseUrl, serviceKey, { auth: { persistSession: false } });

    const { data: userData, error: userError } = await client.auth.getUser(jwt);
    if (userError || !userData?.user) {
      return new Response(JSON.stringify({ error: "Invalid auth" }), { status: 401 });
    }

    const userId = userData.user.id;
    const { data: callRow, error: callError } = await client
      .from("call_sessions")
      .select("id, caller_id, host_id")
      .eq("id", roomName)
      .maybeSingle();

    if (callError || !callRow) {
      return new Response(JSON.stringify({ error: "Call not found" }), { status: 404 });
    }

    if (callRow.caller_id !== userId && callRow.host_id !== userId) {
      return new Response(JSON.stringify({ error: "Not allowed" }), { status: 403 });
    }

    const livekitUrl = Deno.env.get("LIVEKIT_URL")!;
    const apiKey = Deno.env.get("LIVEKIT_API_KEY")!;
    const apiSecret = Deno.env.get("LIVEKIT_API_SECRET")!;

    const now = Math.floor(Date.now() / 1000);
    const secretKey = new TextEncoder().encode(apiSecret);
    const token = await new SignJWT({
      video: {
        roomJoin: true,
        room: roomName,
        canPublish: true,
        canSubscribe: true,
      },
      name: userId,
    })
      .setProtectedHeader({ alg: "HS256", typ: "JWT" })
      .setIssuer(apiKey)
      .setSubject(userId)
      .setIssuedAt(now)
      .setExpirationTime(now + 60 * 60)
      .sign(secretKey);

    return new Response(JSON.stringify({ token, url: livekitUrl }), {
      headers: { "Content-Type": "application/json" },
    });
  } catch (e) {
    return new Response(JSON.stringify({ error: String(e) }), { status: 500 });
  }
});
