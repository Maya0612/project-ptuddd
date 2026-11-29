import {
  ApiError,
  authenticate,
  corsHeaders,
  handleError,
  json,
} from "../_shared/auth.ts";

function requiredText(value: unknown, label: string) {
  if (typeof value !== "string" || !value.trim()) {
    throw new ApiError(400, `${label} không được để trống.`);
  }
  return value.trim();
}

function validateStudentCode(value: unknown) {
  const code = requiredText(value, "Mã sinh viên");

  if (!/^\d{10}$/.test(code)) {
    throw new ApiError(400, "Mã sinh viên phải gồm 10 chữ số.");
  }

  return code;
}

function temporaryPassword() {
  return crypto.randomUUID().replaceAll("-", "").slice(0, 16);
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  if (req.method !== "POST") {
    return json({ error: "Method not allowed" }, 405);
  }

  try {
    const { admin, profile } = await authenticate(req);

    if (
      profile.role !== "admin" ||
      profile.must_change_password !== false
    ) {
      throw new ApiError(403, "Bạn không có quyền quản lý tài khoản.");
    }

    const body = await req.json();

    switch (body.action) {
      // 1. Danh sách tài khoản
      case "list": {
        const { data, error } = await admin
          .from("profiles")
          .select(
            "id, full_name, student_code, class_name, role, must_change_password, created_at",
          )
          .order("full_name");

        if (error) {
          throw new ApiError(500, "Không thể tải danh sách tài khoản.");
        }

        return json({ success: true, accounts: data });
      }

      // 2. Tạo tài khoản sinh viên
      case "create": {
        const fullName = requiredText(body.full_name, "Họ tên");
        const studentCode = validateStudentCode(body.student_code);
        const className = requiredText(body.class_name, "Lớp");

        const email = `${studentCode}@e.tlu.edu.vn`;
        const password = temporaryPassword();

        const { data: existing, error: checkError } = await admin
          .from("profiles")
          .select("id")
          .eq("student_code", studentCode)
          .maybeSingle();

        if (checkError) {
          throw new ApiError(500, "Không thể kiểm tra mã sinh viên.");
        }

        if (existing) {
          throw new ApiError(409, "Mã sinh viên đã tồn tại.");
        }

        const { data, error } = await admin.auth.admin.createUser({
          email,
          password,
          email_confirm: true,
          user_metadata: {
            full_name: fullName,
            student_code: studentCode,
            class_name: className,
          },
        });

        if (error || !data.user) {
          throw new ApiError(
            400,
            "Không thể tạo tài khoản. Email có thể đã tồn tại.",
          );
        }

        const userId = data.user.id;

        const { data: saved, error: saveError } = await admin
          .from("profiles")
          .update({
            full_name: fullName,
            student_code: studentCode,
            class_name: className,
            role: "student",
            must_change_password: true,
          })
          .eq("id", userId)
          .select("id")
          .single();

        if (saveError || !saved) {
          const { error: rollbackError } = await admin.auth.admin.deleteUser(
            userId,
          );

          if (rollbackError) {
            throw new ApiError(
              500,
              "Tạo hồ sơ thất bại và chưa thu hồi được tài khoản. Admin cần kiểm tra Auth.",
            );
          }

          throw new ApiError(500, "Tạo hồ sơ thất bại. Đã thu hồi tài khoản.");
        }

        return json({
          success: true,
          id: userId,
          email,
          temporary_password: password,
        }, 201);
      }

      // 3. Sửa thông tin sinh viên
      case "update": {
        const id = requiredText(body.id, "ID tài khoản");
        const fullName = requiredText(body.full_name, "Họ tên");
        const className = requiredText(body.class_name, "Lớp");

        const { data, error } = await admin
          .from("profiles")
          .update({
            full_name: fullName,
            class_name: className,
          })
          .eq("id", id)
          .eq("role", "student")
          .select("id")
          .maybeSingle();

        if (error) {
          throw new ApiError(500, "Không thể cập nhật hồ sơ.");
        }

        if (!data) {
          throw new ApiError(404, "Không tìm thấy sinh viên.");
        }

        return json({ success: true });
      }

      // 4. Đặt lại mật khẩu sinh viên
      case "reset_password": {
        const id = requiredText(body.id, "ID tài khoản");

        const { data: target, error: targetError } = await admin
          .from("profiles")
          .select("id, role")
          .eq("id", id)
          .maybeSingle();

        if (targetError) {
          throw new ApiError(500, "Không thể kiểm tra tài khoản.");
        }

        if (!target || target.role !== "student") {
          throw new ApiError(403, "Chỉ được đặt lại mật khẩu sinh viên.");
        }

        const password = temporaryPassword();

        // Chặn truy cập nghiệp vụ trước khi reset.
        const { data: flagged, error: flagError } = await admin
          .from("profiles")
          .update({ must_change_password: true })
          .eq("id", id)
          .eq("role", "student")
          .select("id")
          .single();

        if (flagError || !flagged) {
          throw new ApiError(500, "Không thể cập nhật trạng thái tài khoản.");
        }

        const { error: resetError } = await admin.auth.admin.updateUserById(
          id,
          {
            password,
          },
        );

        if (resetError) {
          throw new ApiError(
            500,
            "Reset thất bại. Tài khoản vẫn yêu cầu đổi mật khẩu. Hãy thử lại.",
          );
        }

        return json({
          success: true,
          temporary_password: password,
        });
      }

      default:
        throw new ApiError(400, "Hành động không hợp lệ.");
    }
  } catch (error) {
    return handleError(error);
  }
});
