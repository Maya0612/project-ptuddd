# Nhóm 14 – 65KTPM
## TÊN ĐỀ TÀI: Hệ thống hỗ trợ định hướng và chuẩn bị đồ án tốt nghiệp cho sinh viên

> Tài liệu kỹ thuật và hướng dẫn tổng thể dự án học phần **Phát triển Ứng dụng Di động (PTUDDD)** – Nhóm 14.

---

## 1. Thông tin chung

| Nội dung | Thông tin |
|---|---|
| **Nhóm thực hiện** | Nhóm 14 – Lớp 65KTPM |
| **Học phần** | Phát triển Ứng dụng Di động (PTUDDD) |
| **Giảng viên hướng dẫn** | ThS. Đỗ Oanh Cường |
| **Repository dự án** | [`Maya0612/project-ptuddd`](https://github.com/Maya0612/project-ptuddd) |
| **Nhánh nộp bài chính thức** | `nhom14-65ktpm` |
| **Frontend** | Flutter (Dart SDK ^3.13.5, Flutter 3.24+) – Hỗ trợ Web & Android |
| **Backend & Database** | Supabase (PostgreSQL 17, Row Level Security, RPC Functions) |
| **Edge Functions & AI** | Supabase Edge Functions (Deno/TypeScript) tích hợp Google Gemini API |

**Mục tiêu hệ thống:** Cung cấp nền tảng quản trị và hỗ trợ sinh viên trong suốt giai đoạn chuẩn bị đồ án tốt nghiệp: từ tra cứu kho đồ án khóa trước, nhận gợi ý và đối chiếu mức độ trùng lặp bằng AI, xây dựng đề tài cá nhân thông qua quy trình xét duyệt 2 cấp (Giảng viên → Admin), đến lập kế hoạch chi tiết và theo dõi tiến độ thực hiện.

---

## 2. Tài liệu liên quan

1. [`danhsachnhom.md`](./danhsachnhom.md): Danh sách thành viên, tỷ lệ đóng góp và phân công module chi tiết.
2. [`docs/GIT_WORKFLOW.md`](./docs/GIT_WORKFLOW.md): Quy ước Git, nhánh phát triển, quy trình Pull Request và chuẩn thiết kế CSDL.
3. [`docs/Bao_cao_Nhom14_CSE441.docx`](./docs/Bao_cao_Nhom14_CSE441.docx): Báo cáo tổng kết dự án học phần PTUDDD Nhóm 14.
4. [`docs/De_cuong_project_nhom14.docx`](./docs/De_cuong_project_nhom14.docx): Đề cương chi tiết dự án Nhóm 14.

---

## 3. Phân công module và vai trò thành viên

| Mã TV | Thành viên | Phụ trách chính | Phạm vi nghiệp vụ tích hợp |
|---|---|---|---|
| **TV1** | **Đào Hà Thu** *(Trưởng nhóm)* | Foundation Auth & Quản trị tài khoản | - Kiến trúc Flutter & Supabase.<br>- Quản lý phiên, xác thực, thông tin định danh chỉ đọc trên hồ sơ (`profiles`).<br>- Quy trình bắt buộc đổi mật khẩu lần đầu (`must_change_password`).<br>- Admin chỉ cấp tài khoản sinh viên và đặt lại mật khẩu qua ứng dụng (`manage-accounts`).<br>- Chuẩn hóa theme Burgundy và điều phối tích hợp. |
| **TV2** | **Phạm Kim Anh** | Kho đồ án lịch sử | - Quản lý dữ liệu đồ án khóa trước (`projects`) gắn với lĩnh vực (`fields`).<br>- Tra cứu, tìm kiếm đa tiêu chí, lọc theo bộ môn (`department_name`).<br>- Quyền Admin CRUD đồ án lịch sử qua RPC bảo mật (hệ thống không có chức năng quản lý danh mục lĩnh vực).<br>- Chức năng lưu đồ án yêu thích (`favorites`) dành cho sinh viên. |
| **TV3** | **Trần Đức Trung** | AI gợi ý & Đối chiếu đồ án | - Tích hợp Google Gemini API qua Supabase Edge Function (`ai-topic-suggestions`).<br>- Sinh 3–5 gợi ý đề tài theo sở thích, kỹ năng, định hướng.<br>- Thuật toán đối chiếu tương đồng với kho đồ án đã công bố (`ai_published_projects`).<br>- Tiếp nhận gợi ý AI lưu vào đề tài cá nhân dạng nháp. |
| **TV4** | **Trịnh Mạnh Đức** | Quản lý đề tài & Xét duyệt 2 cấp | - Quản lý đề tài cá nhân của sinh viên (`personal_topics`).<br>- Hỗ trợ nguồn tạo thủ công (`manual`) hoặc từ AI (`ai`).<br>- Luồng sinh viên chọn GVHD và gửi duyệt đề tài.<br>- Quy trình xét duyệt 2 cấp: Giảng viên duyệt Cấp 1 → Admin duyệt Cấp 2.<br>- Xử lý từ chối kèm lý do, chỉnh sửa và gửi lại đề tài. |
| **TV5** | **Vương Tiến Dũng** | Lập kế hoạch & Theo dõi tiến độ | - Quản lý kế hoạch chuẩn bị đồ án (`plans`) và công việc (`tasks`).<br>- Điều kiện tiên quyết: Chỉ đề tài đã phê duyệt (`approved`) mới được lập kế hoạch.<br>- Phân kỳ công việc (Chuẩn bị, Thực hiện, Báo cáo), thời hạn, trạng thái.<br>- Tự động tính toán tiến độ hoàn thành qua view `plan_progress`. |

---

## 4. Mô hình phân quyền người dùng (RBAC)

Hệ thống thiết lập 3 vai trò người dùng độc lập:

1. **Sinh viên (`student`):**
   - Được Admin cấp tài khoản ban đầu; thông tin định danh (họ tên, MSSV, lớp, email, vai trò) là **chỉ đọc (read-only)** đối với người dùng.
   - Bắt buộc phải đổi mật khẩu lần đầu mới được thao tác các nghiệp vụ khác.
   - Tra cứu kho đồ án đã công bố, lọc theo bộ môn (`department_name`); lưu đồ án yêu thích.
   - Nhận 3–5 gợi ý đề tài từ AI và đối chiếu trùng lặp với kho dữ liệu đồ án đã công bố.
   - Quản lý đề tài cá nhân, chọn giảng viên hướng dẫn và gửi đề tài đi xét duyệt (tối đa 1 đề tài đang xét duyệt hoặc đã duyệt).
   - Lập kế hoạch, tạo danh sách công việc và cập nhật tiến độ khi đề tài đã được duyệt chính thức.
2. **Giảng viên (`lecturer`):**
   - Thông tin định danh trên hồ sơ là **chỉ đọc (read-only)**.
   - Tra cứu kho đồ án đã công bố để tham khảo, lọc theo bộ môn.
   - Nhận danh sách đề xuất đề tài từ sinh viên đăng ký mình hướng dẫn.
   - Xét duyệt Cấp 1: Phê duyệt (chuyển tiếp lên Admin) hoặc Từ chối (bắt buộc nhập lý do từ chối rõ ràng).
3. **Quản trị viên (`admin`):**
   - Toàn quyền CRUD dữ liệu kho đồ án lịch sử qua RPC (hệ thống không có chức năng quản lý danh mục lĩnh vực).
   - Quản trị tài khoản: **chỉ cấp tài khoản sinh viên qua ứng dụng** (mã sinh viên, họ tên, lớp, mật khẩu tạm thời) và cấp lại mật khẩu tạm thời khi người dùng quên mật khẩu.
   - Xét duyệt Cấp 2 (Cấp quyết định): Phê duyệt chính thức đề tài cá nhân hoặc Từ chối kèm lý do.

---

## 5. Kiến trúc hệ thống và luồng dữ liệu

### 5.1. Sơ đồ kiến trúc tổng thể

```mermaid
flowchart TB
    subgraph Client["Flutter Application (Web / Android)"]
        UI["Giao diện người dùng (Burgundy Theme)"]
        AUTH_GATE["AuthGate (Kiểm tra phiên & Bắt buộc đổi mật khẩu)"]
        SVC["Application Services (Auth, Repo, AI, Topic, Plan)"]
    end

    subgraph Supabase["Supabase Cloud Platform"]
        AUTH["Supabase Auth (JWT & Session)"]
        
        subgraph Functions["Supabase Edge Functions"]
            EF_ACC["manage-accounts (Cấp tài khoản sinh viên & Reset mật khẩu)"]
            EF_PWD["change-password (Đổi mật khẩu người dùng)"]
            EF_AI["ai-topic-suggestions (Tạo 3-5 gợi ý & Validate)"]
        end

        subgraph Database["PostgreSQL 17 Database"]
            TBL_PROF[("profiles")]
            TBL_PROJ[("projects & fields")]
            TBL_FAV[("favorites")]
            TBL_TOPIC[("personal_topics")]
            TBL_PLAN[("plans & tasks")]
            VW_AI[("ai_published_projects")]
            VW_PROG[("plan_progress")]
            RLS{"Row Level Security & RPC"}
        end
    end

    subgraph External["Dịch vụ ngoài"]
        GEMINI["Google Generative Language API (Gemini)"]
    end

    UI --> AUTH_GATE --> SVC
    SVC --> AUTH
    SVC --> Functions
    SVC --> RLS
    RLS --> Database
    EF_AI --> GEMINI
```

---

### 5.2. Quy trình xác thực và kiểm soát đổi mật khẩu

```mermaid
flowchart TD
    A["Admin cấp tài khoản sinh viên qua ứng dụng"] --> B["Hệ thống tạo mật khẩu tạm thời"]
    B --> C["Sinh viên đăng nhập lần đầu"]
    C --> D{"must_change_password = true?"}
    D -- "Đúng" --> E["Điều hướng bắt buộc sang ChangePasswordScreen"]
    E --> F["Gọi Edge Function change-password"]
    F --> G["Cập nhật mật khẩu mới & set must_change_password = false"]
    G --> H["Truy cập HomeScreen theo phân quyền role"]
    D -- "Sai" --> H
```

---

### 5.3. Quy trình xét duyệt đề tài 2 cấp (Giảng viên → Admin)

```mermaid
sequenceDiagram
    autonumber
    actor SV as Sinh viên
    actor GV as Giảng viên hướng dẫn
    actor AD as Quản trị viên (Admin)
    participant DB as PostgreSQL (personal_topics)

    SV->>DB: Tạo đề tài nháp (manual hoặc từ AI gợi ý)
    SV->>DB: Chọn GVHD & Gửi duyệt (submit_personal_topic)
    Note over DB: approval_status = 'pending_lecturer'<br/>Khóa chỉnh sửa nội dung
    
    GV->>DB: Xem hàng đợi duyệt (get_topic_review_queue)
    alt Giảng viên từ chối Cấp 1
        GV->>DB: review_topic_as_lecturer('rejected', lý_do)
        Note over DB: approval_status = 'rejected_lecturer'
        SV->>DB: Mở khóa: Sửa nội dung & Gửi duyệt lại từ đầu
    else Giảng viên đồng ý Cấp 1
        GV->>DB: review_topic_as_lecturer('approved')
        Note over DB: approval_status = 'pending_admin'
        
        AD->>DB: Xem hàng đợi duyệt Cấp 2
        alt Admin từ chối Cấp 2
            AD->>DB: review_topic_as_admin('rejected', lý_do)
            Note over DB: approval_status = 'rejected_admin'
            SV->>DB: Mở khóa: Sửa nội dung & Gửi duyệt lại
        else Admin phê duyệt Cấp 2
            AD->>DB: review_topic_as_admin('approved')
            Note over DB: approval_status = 'approved'<br/>Đề tài chính thức hoàn tất duyệt
            SV->>DB: Kích hoạt quyền lập Kế hoạch & Quản lý tiến độ
        end
    end
```

---

## 6. Cấu trúc cơ sở dữ liệu và bảo mật

### 6.1. Bảng dữ liệu và View nghiệp vụ

| Bảng / View | Mục đích sử dụng | Cơ chế bảo vệ chính |
|---|---|---|
| `profiles` | Thông tin người dùng, MSSV, lớp, vai trò (`role`), cờ `must_change_password`. | Toàn bộ thông tin định danh là **chỉ đọc (read-only)** đối với người dùng; người dùng không tự sửa thông tin định danh hay vai trò của mình. |
| `fields` | Danh mục chuyên ngành / lĩnh vực dùng liên kết đồ án. | RLS: Đọc công khai cho authenticated; hệ thống không có chức năng quản lý danh mục lĩnh vực. |
| `projects` | Dữ liệu kho đồ án tốt nghiệp lịch sử các khóa trước. | RLS & RPC: Sinh viên/GV chỉ tra cứu bản ghi `published`, hỗ trợ lọc theo bộ môn (`department_name`). Admin CRUD qua RPC `save_historical_project` và `delete_repository_project`. |
| `favorites` | Đồ án yêu thích của sinh viên (Khóa chính kép `user_id, project_id`). | RLS: Chỉ sinh viên được quản lý danh sách yêu thích của mình. |
| `personal_topics` | Đề tài nghiên cứu cá nhân của sinh viên. | RLS & RPC: Sinh viên sở hữu; ràng buộc 1 đề tài active; quy trình duyệt 2 cấp; bảo mật lý do từ chối. |
| `plans` | Kế hoạch thực hiện đề tài. | RLS: Ràng buộc khóa ngoại với `personal_topics`, chỉ tạo khi đề tài đã `approved`. |
| `tasks` | Đầu việc thuộc kế hoạch (phase, title, description, due_date, status, order_index). | RLS: Chỉ chủ sở hữu kế hoạch được thêm, sửa, xóa, đánh dấu hoàn thành công việc. |
| `ai_published_projects` | View cung cấp dữ liệu đồ án đối chiếu cho AI. | View bảo mật loại bỏ hoàn toàn thông tin định danh sinh viên (PII), chỉ hiển thị đồ án `published`. |
| `plan_progress` | View thống kê tiến độ % hoàn thành của từng kế hoạch. | Tự động tính toán dựa trên tỷ lệ `tasks` trạng thái `done`. |

### 6.2. Danh sách RPC (Stored Procedures) cốt lõi

- `save_historical_project(p_data, p_project_id)`: Admin thêm mới hoặc cập nhật đồ án vào kho lịch sử.
- `delete_repository_project(p_project_id)`: Admin xóa đồ án khỏi kho lịch sử.
- `get_available_lecturers()`: Lấy danh sách giảng viên khả dụng để sinh viên chọn hướng dẫn.
- `submit_personal_topic(p_topic_id, p_lecturer_id)`: Sinh viên gửi đề tài đi xét duyệt; kiểm tra chỉ cho phép tối đa 1 đề tài active.
- `get_topic_review_queue()`: Lấy danh sách đề tài cần duyệt theo đúng cấp (Giảng viên thấy đề tài phân công cho mình; Admin thấy đề tài đã qua Cấp 1).
- `review_topic_as_lecturer(p_topic_id, p_decision, p_reason)`: Giảng viên duyệt Cấp 1 (bắt buộc lý do nếu từ chối).
- `review_topic_as_admin(p_topic_id, p_decision, p_reason)`: Admin duyệt Cấp 2 (bắt buộc lý do nếu từ chối).
- `owns_personal_topic(p_topic_id)`: Kiểm tra quyền sở hữu đề tài đã duyệt trước khi thao tác kế hoạch.

### 6.3. Supabase Edge Functions

1. **`manage-accounts`**:
   - Xác thực quyền `admin` và kiểm tra `must_change_password == false`.
   - **Chỉ cấp tài khoản cho sinh viên (`role: student`) qua ứng dụng** với mã sinh viên, họ tên, lớp và mật khẩu tạm thời.
   - Hỗ trợ Admin đặt lại mật khẩu cho tài khoản sinh viên khi quên mật khẩu.
2. **`change-password`**:
   - Xác thực người dùng hiện tại; kiểm tra mật khẩu cũ hợp lệ trước khi cập nhật mật khẩu mới.
   - Cập nhật cờ `must_change_password = false` để giải phóng quyền truy cập ứng dụng.
3. **`ai-topic-suggestions`**:
   - Chỉ cho phép sinh viên đã hoàn thành đổi mật khẩu sử dụng.
   - Nhận sở thích, kỹ năng, định hướng; gọi Google Gemini API với schema bắt buộc trả về từ **3 đến 5 đề tài**.
   - Kiểm tra tính hợp lệ của từng trường dữ liệu trả về trước khi phản hồi về ứng dụng client.
   - Tuyệt đối bảo mật `GEMINI_API_KEY` phía server, không để lộ cho client.

### 6.4. Danh mục Migration SQL chính thức

Hệ thống sử dụng **10 file migration SQL chính thức** tại `nhom14-65ktpm/supabase/migrations/`:
1. `20261128000001_foundation_auth.sql`: Hồ sơ `profiles`, trigger tạo tài khoản, RLS cơ sở.
2. `20261128000002_project_repository.sql`: Kho đồ án `projects`, `fields`, `favorites`, view `ai_published_projects`.
3. `20261128000003_personal_topics.sql`: Bảng `personal_topics` và chính sách sở hữu.
4. `20261128000004_planning_progress.sql`: Bảng `plans`, `tasks`, trigger và view `plan_progress`.
5. `20261129000005_repository_read_access.sql`: Phân quyền đọc kho đồ án công bố.
6. `20261129000006_account_management.sql`: Quản lý tài khoản và cờ `must_change_password`.
7. `20261129000007_personal_topic_approval.sql`: Quy chuẩn trạng thái đề tài cá nhân.
8. `20261129000008_two_level_topic_approval.sql`: Quy trình xét duyệt đề tài 2 cấp (GVHD → Admin) và 5 RPC cốt lõi.
9. `20261129000009_repository_planning_access.sql`: Ràng buộc lập kế hoạch trên đề tài đã duyệt.
10. `20261129000010_account_security.sql`: Tăng cường bảo mật tài khoản và phân quyền.

---

## 7. Cấu trúc thư mục mã nguồn

```text
nhom14-65ktpm/
├── danhsachnhom.md                     # Bảng phân công và danh sách thành viên
├── README.md                           # Tài liệu tổng quan kỹ thuật dự án
├── docs/
│   ├── GIT_WORKFLOW.md                 # Quy chuẩn phát triển Git/GitHub
│   ├── Bao_cao_Nhom14_CSE441.docx      # Báo cáo tổng kết dự án học phần PTUDDD
│   └── De_cuong_project_nhom14.docx    # Đề cương chi tiết dự án Nhóm 14
├── supabase/
│   ├── config.jsonc                    # Cấu hình dự án Supabase & Functions
│   ├── functions/
│   │   ├── _shared/                    # Module xác thực & CORS dùng chung
│   │   ├── ai-topic-suggestions/       # Edge Function gợi ý đề tài bằng Gemini
│   │   ├── change-password/            # Edge Function đổi mật khẩu bắt buộc
│   │   └── manage-accounts/            # Edge Function cấp & reset tài khoản
│   └── migrations/                     # 10 migration SQL schema, RLS và RPC chính thức
└── src/
    ├── pubspec.yaml                    # Cấu hình dependencies Flutter
    ├── env.json.example                # File mẫu cấu hình kết nối Supabase
    ├── env.json                        # Cấu hình runtime (đã bảo mật)
    ├── lib/
    │   ├── core/                       # Cấu hình Supabase & AppTheme Burgundy
    │   ├── models/                     # Data Models (Profile, Project, Topic, Plan, AI)
    │   ├── screens/                    # Màn hình giao diện theo từng phân hệ nghiệp vụ
    │   ├── services/                   # Business Services kết nối Database & Edge Functions
    │   ├── widgets/                    # UI Components tái sử dụng & Badges trạng thái
    │   └── main.dart                   # Điểm khởi chạy ứng dụng
    └── test/                           # Bộ kiểm thử tự động (Unit & Widget Tests)
```

---

## 8. Hướng dẫn cài đặt và khởi chạy ứng dụng

### 8.1. Yêu cầu môi trường

- **Flutter SDK:** Phiên bản 3.24 trở lên (khuyến nghị Flutter 3.47+ với Dart SDK `^3.13.5`).
- **Google Chrome:** Dùng để chạy và kiểm thử nhanh trên nền tảng Web.
- **Android Studio / Android SDK:** Chạy trên máy ảo Android (AVD) hoặc thiết bị thật.

### 8.2. Cấu hình biến môi trường kết nối (`env.json`)

Trong thư mục `nhom14-65ktpm/src/`, tạo file `env.json` dựa trên mẫu `env.json.example`:
```powershell
# Di chuyển vào thư mục src
cd nhom14-65ktpm\src

# Tạo file cấu hình từ file mẫu
Copy-Item env.json.example env.json
```

Nội dung file `env.json` bao gồm URL dự án và Publishable/Anon Key của Supabase:
```json
{
  "SUPABASE_URL": "https://<your-project-id>.supabase.co",
  "SUPABASE_ANON_KEY": "<your-publishable-anon-key>"
}
```
> ⚠️ **Quy tắc an toàn:** Chỉ sử dụng Anon/Publishable Key (cho phép dùng trong client app). Tuyệt đối **KHÔNG** đưa `service_role key`, secret key, database password hay AI API key vào file này.

### 8.3. Khởi chạy ứng dụng

Di chuyển vào thư mục chứa mã nguồn Flutter:
```powershell
cd nhom14-65ktpm\src
```

1. **Chạy trên trình duyệt Google Chrome (Web):**
   ```powershell
   flutter run -d chrome --dart-define-from-file=env.json
   ```

2. **Chạy trên máy ảo hoặc thiết bị Android:**
   - Liệt kê danh sách thiết bị đang kết nối:
     ```powershell
     flutter devices
     ```
   - Chạy trên thiết bị Android:
     ```powershell
     flutter run -d android --dart-define-from-file=env.json
     ```
   - Hoặc chỉ định trực tiếp máy ảo cụ thể:
     ```powershell
     flutter run -d emulator-5554 --dart-define-from-file=env.json
     ```

### 8.4. Kiểm tra chất lượng mã nguồn và kiểm thử tự động

Thực hiện kiểm tra tĩnh và chạy kiểm thử tự động trực tiếp với cờ cấu hình `--no-pub`:
```powershell
cd nhom14-65ktpm\src

# Kiểm tra phân tích tĩnh (đạt No issues found)
flutter analyze --no-pub

# Chạy bộ kiểm thử tự động tích hợp
flutter test test/two_level_approval_test.dart test/ai_project_comparison_service_test.dart test/home_screen_test.dart test/personal_topic_model_test.dart test/planning_tab_screen_test.dart --no-pub
```

---

## 9. Nguyên tắc an toàn và bảo mật thông tin

1. **Bảo mật khóa API:** Mọi tương tác với Google Gemini API đều được đóng gói trong Edge Function `ai-topic-suggestions`. Khóa `GEMINI_API_KEY` chỉ được lưu trong Supabase Secrets, tuyệt đối không xuất hiện trong mã nguồn client Flutter hay lịch sử Git.
2. **Không tự do đăng ký tài khoản:** Ứng dụng loại bỏ luồng đăng ký mở ngoài màn hình đăng nhập. Tài khoản do Admin cấp phát tập trung (chỉ cấp tài khoản sinh viên qua ứng dụng) nhằm đảm bảo bảo mật và đúng đối tượng người dùng.
3. **Profile định danh chỉ đọc:** Thông tin định danh trên hồ sơ (họ tên, mã sinh viên, lớp, email, vai trò) là chỉ đọc đối với người dùng, ngăn chặn việc tự ý thay đổi thông tin hoặc vai trò cá nhân.
4. **Bảo vệ dữ liệu bằng RLS:** Toàn bộ quyền thao tác dữ liệu được thực thi bởi PostgreSQL Row Level Security và các Security Definer Functions kiểm tra vai trò tại server, không phụ thuộc vào trạng thái ẩn/hiện nút trên UI Flutter.
5. **Bảo vệ dữ liệu cá nhân (PII):** View `ai_published_projects` và giao diện tra cứu đồ án lịch sử của sinh viên/giảng viên không để lộ thông tin liên lạc hay dữ liệu nhạy cảm của các sinh viên khóa trước.
