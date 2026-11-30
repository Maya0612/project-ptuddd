# Danh Sách Thành Viên - Nhóm 14

- **Lớp học phần / Lớp sinh hoạt:** 65KTPM
- **Tên đề tài / Ứng dụng:** Xây dựng hệ thống hỗ trợ định hướng và chuẩn bị đồ án tốt nghiệp cho sinh viên
- **Mục tiêu tổng quát:** Xây dựng một hệ thống đa nền tảng (Flutter + Supabase) hỗ trợ sinh viên chủ động định hướng và chuẩn bị thực hiện đồ án tốt nghiệp thông qua việc tra cứu dữ liệu đồ án các khóa trước, sử dụng AI để tham khảo và đối chiếu hướng đề tài, quản lý đề tài cá nhân và lập kế hoạch học tập, thực hiện.
- **Giảng viên hướng dẫn:** ThS. Đỗ Oanh Cường
- **Repository nhóm:** `Maya0612/project-ptuddd` (nhánh nộp bài chính thức: `nhom14-65ktpm`)
- **Tài liệu dự án liên quan:**
  - [`README.md`](./README.md) – Báo cáo kỹ thuật tổng thể hệ thống
  - [`docs/GIT_WORKFLOW.md`](./docs/GIT_WORKFLOW.md) – Quy trình Git & CSDL
  - [`docs/Bao_cao_Nhom14_CSE441.docx`](./docs/Bao_cao_Nhom14_CSE441.docx) – Báo cáo tổng kết dự án học phần
  - [`docs/De_cuong_project_nhom14.docx`](./docs/De_cuong_project_nhom14.docx) – Đề cương chi tiết dự án

## Bảng Thông Tin Thành Viên

| STT | Họ và Tên | Mã Sinh Viên | Lớp Sinh Hoạt | Vai Trò | Nhiệm Vụ Phân Công | Đóng Góp (%) | Email |
| :---: | --------- | :----------: | :-----------: | ------- | ------------------- | :----------: | ----- |
| 1 | Đào Hà Thu | 2351170623 | 65KTPM | Trưởng nhóm | Kiến trúc tổng thể; thiết lập Flutter và Supabase; xác thực, phân quyền và quản lý tài khoản; đăng nhập, đăng xuất, đổi mật khẩu; Dashboard và điều hướng theo ba vai trò; RLS nền tảng; thống nhất CSDL, UI chung và tích hợp hệ thống | 100% | 2351170623@e.tlu.edu.vn |
| 2 | Phạm Kim Anh | 2351170572 | 65KTPM | Thành viên | Kho đồ án lịch sử , tìm kiếm/lọc theo bộ môn, sinh viên lưu yêu thích, Admin CRUD đồ án lịch sử qua RPC (hệ thống không có chức năng quản lý lĩnh vực) | 100% | 2351170572@e.tlu.edu.vn |
| 3 | Trần Đức Trung | 2251162191 | 64HTTT1 | Thành viên | AI gợi ý (3–5 đề tài) & đối chiếu kho đồ án đã công bố qua Gemini Edge Function, kiểm tra kiểu dữ liệu I/O AI, bảo mật API key | 80% | 2251162191@e.tlu.edu.vn |
| 4 | Trịnh Mạnh Đức | 2251243284 | 64ĐTVT3 | Thành viên | Quản lý đề tài cá nhân, chọn GVHD, luồng xét duyệt 2 cấp (Giảng viên → Admin), xử lý từ chối kèm lý do, sửa và gửi lại đề tài | 85% | 2251243284@e.tlu.edu.vn |
| 5 | Vương Tiến Dũng | 2351170586 | 65KTPM | Thành viên | Lập kế hoạch & theo dõi tiến độ, ràng buộc chỉ đề tài đã duyệt mới được lập kế hoạch, quản lý công việc và tiến độ | 100% | 2351170586@e.tlu.edu.vn |

## Phân Công Chi Tiết Và Quy Ước Branch Cá Nhân

> **Nguyên tắc phối hợp:** Mỗi thành viên chịu trách nhiệm chính về module được giao. TV1 phụ trách kiến trúc, nền tảng và tích hợp tổng thể, không có nghĩa là phải tự viết lại toàn bộ chức năng của các thành viên khác.

| Mã TV | Thành Viên | Branch Cá Nhân Cố Định | Bảng CSDL Chính | Phạm Vi Nhiệm Vụ Chi Tiết |
| :---: | ---------- | ---------------------- | --------------- | ------------------------- |
| **TV1** | Đào Hà Thu (Trưởng nhóm) | `feature/nhom14/foundation-auth` | `profiles` (và tổng hợp toàn schema) | - Kiến trúc tổng thể và cấu trúc dự án Flutter.<br>- Thiết lập môi trường và kết nối Supabase Cloud.<br>- Supabase Auth: đăng nhập, kiểm tra `must_change_password`, điều hướng đổi mật khẩu bắt buộc.<br>- Admin chỉ cấp tài khoản sinh viên qua ứng dụng và đặt lại mật khẩu qua Edge Function `manage-accounts`.<br>- Thiết kế & quản lý bảng `profiles` (toàn bộ thông tin định danh là chỉ đọc đối với người dùng), phân quyền 3 role (`student`, `lecturer`, `admin`) và RLS nền tảng.<br>- Chuẩn hóa theme Burgundy, điều phối và hoàn thiện tích hợp mã nguồn. |
| **TV2** | Phạm Kim Anh | `feature/nhom14/project-repository` | `projects`, `fields`, `favorites` | - Phụ trách phân hệ kho đồ án tốt nghiệp lịch sử.<br>- Quản lý dữ liệu đồ án khóa trước (`projects`) phân loại theo chuyên ngành (`fields`).<br>- Chức năng tìm kiếm đa tiêu chí, bộ lọc theo bộ môn (`department_name`).<br>- Cơ chế Admin toàn quyền CRUD đồ án lịch sử qua RPC bảo mật (`save_historical_project`, `delete_repository_project`; không có chức năng quản lý danh mục lĩnh vực).<br>- Chức năng lưu đồ án yêu thích (`favorites`) dành riêng cho sinh viên. |
| **TV3** | Trần Đức Trung | `feature/nhom14/ai-suggestions` | Đối chiếu `projects` (đã công bố) | - Phụ trách chức năng AI gợi ý và đối chiếu đề tài.<br>- Tích hợp Google Gemini API qua Supabase Edge Function (`ai-topic-suggestions`).<br>- Sinh từ 3 đến 5 đề tài dựa trên thông tin sở thích, kỹ năng, định hướng của sinh viên.<br>- Thuật toán đối chiếu mức độ tương đồng với kho đồ án đã công bố (`ai_published_projects`).<br>- Lưu đề tài được chọn sang `personal_topics` với nguồn `ai` và trạng thái `draft`.<br>- Xác thực người dùng và bảo mật API key phía server. |
| **TV4** | Trịnh Mạnh Đức | `feature/nhom14/personal-topics` | `personal_topics` | - Phụ trách quản lý đề tài nghiên cứu cá nhân của sinh viên.<br>- Hỗ trợ đề tài tạo thủ công (`manual`) hoặc tiếp nhận từ gợi ý AI (`ai`).<br>- Luồng sinh viên chọn giảng viên hướng dẫn và gửi đề tài đi xét duyệt.<br>- Quy trình xét duyệt 2 cấp: Giảng viên duyệt Cấp 1 → Admin duyệt Cấp 2.<br>- Cơ chế từ chối bắt buộc có lý do; sinh viên được sửa nội dung và gửi duyệt lại.<br>- Khóa chỉnh sửa khi đề tài đang trong quá trình xét duyệt hoặc đã phê duyệt; giới hạn 1 đề tài active. |
| **TV5** | Vương Tiến Dũng | `feature/nhom14/planning-progress` | `plans`, `tasks` | - Phụ trách lập kế hoạch và theo dõi tiến độ chuẩn bị đồ án.<br>- Ràng buộc điều kiện tiên quyết: Chỉ đề tài đã được phê duyệt (`approved`) mới được lập kế hoạch.<br>- Quản lý đầu việc (`tasks`): phân kỳ (Chuẩn bị, Thực hiện, Báo cáo), thời hạn, trạng thái (`todo`, `in_progress`, `done`).<br>- Tự động tính toán tiến độ hoàn thành dựa trên view `plan_progress`.<br>- Ràng buộc toàn vẹn: xóa kế hoạch tự động xóa các công việc liên kết. |
**Ghi chú:** Trong quá trình thực hiện xây dựng hệ thống các thành viên có thể tạo thêm nhánh riêng theo mẫu "feature/nhom14/..."

> **Tài liệu quy trình bắt buộc:** Toàn bộ thành viên đọc kỹ hướng dẫn Git/GitHub, Pull Request, Review, Merge, Issue/Project Board và quy ước thiết kế CSDL tại [`docs/GIT_WORKFLOW.md`](./docs/GIT_WORKFLOW.md) trước khi bắt đầu code.

## Hướng Dẫn Thiết Lập Môi Trường Và Khởi Chạy Ứng Dụng

### 1. Yêu cầu môi trường
- **Flutter SDK:** Phiên bản 3.24 trở lên (khuyến nghị Flutter 3.47+ tương thích Dart SDK `^3.13.5` theo `src/pubspec.yaml`). Kiểm tra bằng `flutter --version`.
- **IDE:** Android Studio hoặc VS Code (đã cài đặt tiện ích mở rộng **Flutter** và **Dart**).
- **Môi trường chạy/kiểm thử:**
  - Thiết bị Android thật (đã bật USB Debugging) hoặc máy ảo Android Emulator (AVD).
  - Hoặc Windows Desktop (đã cài *Desktop development with C++* qua Visual Studio Build Tools).
- **Git:** Đã cấu hình danh tính trùng khớp GitHub cá nhân (`git config --global user.name` và `git config --global user.email`).

---

### 2. Các bước thiết lập và khởi chạy ứng dụng

#### Bước 1: Di chuyển vào thư mục mã nguồn
Mở Terminal/Command Prompt tại thư mục gốc repository và di chuyển vào `nhom14-65ktpm/src`:
```bash
cd nhom14-65ktpm/src
```

#### Bước 2: Cài đặt các gói phụ thuộc (Dependencies)
```bash
flutter pub get
```

#### Bước 3: Cấu hình biến môi trường kết nối Supabase (`env.json`)
Ứng dụng sử dụng cơ chế nạp biến môi trường an toàn tại thời điểm biên dịch qua cờ `--dart-define-from-file=env.json`:
1. Trong thư mục `nhom14-65ktpm/src/`, tạo một tệp mới tên là `env.json` dựa theo mẫu `env.json.example`:
   ```bash
   # Windows PowerShell:
   Copy-Item env.json.example env.json

   # Linux / macOS / Git Bash:
   cp env.json.example env.json
   ```
2. Mở file `env.json` vừa tạo và điền thông tin dự án Supabase dùng chung của nhóm (lấy từ Trưởng nhóm TV1, **tuyệt đối không chia sẻ công khai**):
   ```json
   {
     "SUPABASE_URL": "https://<your-project-id>.supabase.co",
     "SUPABASE_ANON_KEY": "<your-publishable-or-anon-key>"
   }
   ```
   > ⚠️ **Quy tắc bảo mật bắt buộc:** Tệp `env.json` đã được đưa vào `.gitignore`. Tuyệt đối **KHÔNG** commit `env.json`, API key bí mật (`service_role`), mật khẩu Database lên Git.

#### Bước 4: Kiểm tra thiết bị sẵn sàng
```bash
flutter devices
```

#### Bước 5: Khởi chạy ứng dụng
Chạy ứng dụng kèm cờ nạp cấu hình `env.json`:
```bash
# Khởi chạy trên Google Chrome (Web):
flutter run -d chrome --dart-define-from-file=env.json

# Khởi chạy trên Android (thiết bị thật hoặc máy ảo):
flutter run -d android --dart-define-from-file=env.json

# Hoặc chỉ định trực tiếp máy ảo cụ thể:
flutter run -d emulator-5554 --dart-define-from-file=env.json
```

#### Bước 6: Chạy kiểm thử tự động (Unit & Widget Tests)
Trước khi tạo commit hoặc mở Pull Request, chạy kiểm thử để đảm bảo không làm gãy mã nguồn nền tảng:
```bash
flutter test --dart-define-from-file=env.json
```

---

### 3. Quy trình làm việc với Git cho từng thành viên

1. **Đồng bộ nhánh nhóm trước khi làm việc:**
   ```bash
   git checkout nhom14-65ktpm
   git pull origin nhom14-65ktpm
   ```
2. **Chuyển sang nhánh tính năng cá nhân:**
   Mỗi thành viên làm việc trên nhánh chuẩn `feature/nhom14/<ten-tinh-nang>`:
   ```bash
   # Nếu nhánh chưa tồn tại ở local:
   git checkout -b feature/nhom14/<ten-tinh-nang>
   git push -u origin feature/nhom14/<ten-tinh-nang>

   # Nếu nhánh đã có:
   git checkout feature/nhom14/<ten-tinh-nang>
   git merge nhom14-65ktpm
   ```
3. **Commit đúng quy chuẩn:**
   Chỉ stage thư mục nhóm:
   ```bash
   git status
   git add nhom14-65ktpm/
   git commit -m "feat(nhom14): <mô tả công việc đã làm>"
   git push origin feature/nhom14/<ten-tinh-nang>
   ```
4. **Mở Pull Request (PR):**
   - Base branch: `nhom14-65ktpm`
   - Compare branch: `feature/nhom14/<ten-tinh-nang>`
   - Nhờ thành viên khác review trước khi merge. Không xóa các nhánh feature cố định.

---

### 4. Xử lý các lỗi thiết lập thường gặp

- **Lỗi: `⚠️ CẢNH BÁO: Chưa tìm thấy SUPABASE_URL hoặc SUPABASE_ANON_KEY`:**
  - *Nguyên nhân:* Bạn quên truyền cờ `--dart-define-from-file=env.json` khi chạy lệnh `flutter run`.
  - *Khắc phục:* Đảm bảo file `nhom14-65ktpm/src/env.json` đã được tạo và luôn chạy kèm tham số: `flutter run --dart-define-from-file=env.json`.
- **Lỗi: `CocoaPods not installed` hoặc thiếu Visual Studio C++ Build Tools:**
  - *Khắc phục:* Nếu chạy trên Windows Desktop, cần cài đặt Visual Studio Community (tích chọn *Desktop development with C++*). Nếu chạy trên Android, mở Android Studio và chạy máy ảo Android Emulator để thay thế.
- **Lỗi: `Target of URI doesn't exist` hoặc xung đột package:**
  - *Khắc phục:* Chạy `flutter clean` rồi chạy lại `flutter pub get`.
- **Lỗi: Git báo `non-fast-forward` khi push:**
  - *Khắc phục:* Chạy `git pull --rebase origin feature/nhom14/<ten-tinh-nang>` rồi mới `git push`.
