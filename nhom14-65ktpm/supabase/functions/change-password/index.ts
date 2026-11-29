import {
  ApiError,
  authenticate,
  corsHeaders,
  handleError,
  json,
} from "../_shared/auth.ts";

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  if (req.method !== "POST") {
    return json({ error: "Method not allowed" }, 405);
  }

  try {
    const { admin, authClient, user } = await authenticate(req);

    const body = await req.json();

    const currentPassword = body.current_password;
    const newPassword = body.new_password;
    const confirmPassword = body.confirm_password;

    if (
      typeof currentPassword !== "string" ||
      typeof newPassword !== "string" ||
      typeof confirmPassword !== "string"
    ) {
      throw new ApiError(400, "Dữ liệu không hợp lệ.");
    }

    if (newPassword.length < 6 || newPassword.length > 72) {
      throw new ApiError(
        400,
        "Mật khẩu phải có từ 6 đến 72 ký tự.",
      );
    }

    if (newPassword !== confirmPassword) {
      throw new ApiError(400, "Mật khẩu xác nhận không khớp.");
    }

    if (
      newPassword === currentPassword ||
      newPassword === "123456"
    ) {
      throw new ApiError(400, "Hãy sử dụng mật khẩu mới.");
    }

    if (!user.email) {
      throw new ApiError(400, "Tài khoản chưa có email.");
    }

    const { data: verified, error: verifyError } = await authClient.auth
      .signInWithPassword({
        email: user.email,
        password: currentPassword,
      });

    if (verifyError || verified.user?.id !== user.id) {
      throw new ApiError(400, "Mật khẩu hiện tại không đúng.");
    }

    const { error: passwordError } = await admin.auth.admin.updateUserById(
      user.id,
      {
        password: newPassword,
      },
    );

    if (passwordError) {
      throw new ApiError(500, "Không thể đổi mật khẩu.");
    }

    const { data: updated, error: profileError } = await admin
      .from("profiles")
      .update({ must_change_password: false })
      .eq("id", user.id)
      .select("id")
      .single();

    if (profileError || !updated) {
      throw new ApiError(
        500,
        "Mật khẩu đã đổi nhưng chưa cập nhật được hồ sơ. " +
          "Hãy dùng mật khẩu mới để thử lại hoặc liên hệ Admin.",
      );
    }

    return json({
      success: true,
      message: "Đổi mật khẩu thành công.",
    });
  } catch (error) {
    return handleError(error);
  }
});
