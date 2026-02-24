import { serve } from "https://deno.land/std@0.224.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

async function sendFcm(token: string, title: string, body: string, data: Record<string, string>) {
  const serverKey = Deno.env.get("FCM_SERVER_KEY");
  if (!serverKey) return;

  await fetch("https://fcm.googleapis.com/fcm/send", {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      Authorization: `key=${serverKey}`,
    },
    body: JSON.stringify({
      to: token,
      notification: { title, body },
      data,
    }),
  });
}

serve(async () => {
  const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  const client = createClient(supabaseUrl, serviceKey, { auth: { persistSession: false } });

  const { data, error } = await client.rpc("bill_active_calls");
  if (error) {
    return new Response(JSON.stringify({ error: error.message }), { status: 500 });
  }

  if (Array.isArray(data)) {
    for (const row of data) {
      if (row.ended_reason !== "insufficient_balance") continue;
      const { data: userRow } = await client
        .from("users")
        .select("fcm_token")
        .eq("id", row.host_id)
        .maybeSingle();

      const token = userRow?.fcm_token as string | undefined;
      if (!token) continue;

      await sendFcm(
        token,
        "Call ended",
        "Caller balance ended the call.",
        { callId: row.call_id, reason: row.ended_reason },
      );
    }
  }

  return new Response(JSON.stringify({ ok: true }), { status: 200 });
});
