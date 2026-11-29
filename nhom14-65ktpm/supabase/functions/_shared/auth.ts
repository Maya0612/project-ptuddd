import { createClient } from "npm:@supabase/supabase-js@2";

export const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

export function json(data: unknown, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: {
      ...corsHeaders,
      "Content-Type": "application/json",
    },
  });
}

export class ApiError extends Error {
  constructor(public status: number, message: string) {
    super(message);
  }
}

export async function authenticate(req: Request) {
  const token = req.headers
    .get("Authorization")
    ?.match(/^Bearer\s+(\S+)$/i)?.[1];

  if (!token) {
    throw new ApiError(401, "Bạn chưa đăng nhập.");
  }

  const url = Deno.env.get("SUPABASE_URL");
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY");

  if (!url || !serviceKey || !anonKey) {
    throw new ApiError(500, "Thiếu cấu hình máy chủ.");
  }

  const options = {
    auth: {
      autoRefreshToken: false,
      persistSession: false,
    },
  };

  const admin = createClient(url, serviceKey, options);
  const authClient = createClient(url, anonKey, options);

  const { data, error } = await authClient.auth.getUser(token);

  if (error || !data.user) {
    throw new ApiError(401, "Phiên đăng nhập không hợp lệ.");
  }

  const user = data.user;

  const { data: profile, error: profileError } = await admin
    .from("profiles")
    .select("id, role, must_change_password")
    .eq("id", user.id)
    .single();

  if (profileError || !profile) {
    throw new ApiError(403, "Không tìm thấy hồ sơ tài khoản.");
  }

  return { admin, authClient, user, profile };
}

export function handleError(error: unknown) {
  if (error instanceof ApiError) {
    return json({ error: error.message }, error.status);
  }

  return json({ error: "Lỗi xử lý trên máy chủ." }, 500);
}
