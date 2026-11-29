import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nhom14_app/core/theme/app_theme.dart';
import 'package:nhom14_app/screens/home_screen.dart';
import 'package:nhom14_app/screens/manage_accounts_screen.dart';
import 'package:nhom14_app/screens/module_placeholder_screen.dart';
import 'package:nhom14_app/screens/project_approval_screen.dart';
import 'package:nhom14_app/screens/project_repository_screen.dart';

void main() {
  void setupDesktopViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  testWidgets(
    'HomeScreen renders overview sections, quick access modules, and navigation controls for student',
    (WidgetTester tester) async {
      setupDesktopViewport(tester);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const HomeScreen(
            title: 'Trang Chủ Kiểm Thử',
            initialProfile: {
              'id': 'test-student-id',
              'full_name': 'Nguyễn Văn A',
              'student_code': '2151060001',
              'class_name': '65KTPM',
              'role': 'student',
            },
          ),
        ),
      );

      // 1. Kiểm tra AppBar và Header
      expect(find.text('Trang Chủ Kiểm Thử'), findsOneWidget);
      expect(find.textContaining('Xin chào, Nguyễn Văn A'), findsOneWidget);
      expect(find.text('Sinh viên'), findsOneWidget);

      // 2. Kiểm tra khu vực truy cập nhanh gồm 5 module dành cho student
      expect(find.text('Truy cập nhanh'), findsOneWidget);
      expect(find.byKey(const ValueKey('quick_access_1')), findsOneWidget);
      expect(find.byKey(const ValueKey('quick_access_2')), findsOneWidget);
      expect(find.byKey(const ValueKey('quick_access_3')), findsOneWidget);
      expect(find.byKey(const ValueKey('quick_access_4')), findsOneWidget);
      expect(find.byKey(const ValueKey('quick_access_5')), findsOneWidget);

      // 3. Kiểm tra điều hướng: Bấm vào module 'AI gợi ý' qua ValueKey
      await tester.tap(find.byKey(const ValueKey('quick_access_2')));
      await tester.pumpAndSettle();

      // Màn hình placeholder tương ứng xuất hiện với thông tin TV phụ trách
      expect(find.byType(ModulePlaceholderScreen), findsOneWidget);
      expect(find.text('AI gợi ý & đối chiếu đề tài'), findsWidgets);
      expect(find.text('Phụ trách: TV3 – Trần Đức Trung'), findsOneWidget);
      expect(
        find.text('Module đang trong quá trình phát triển'),
        findsOneWidget,
      );

      // 4. Quay lại tab Tổng quan bằng Navigation Sidebar
      await tester.tap(find.byKey(const ValueKey('nav_item_0')));
      await tester.pumpAndSettle();

      expect(find.text('Truy cập nhanh'), findsOneWidget);

      // 5. Bấm nút đăng xuất ở Header -> hiển thị Dialog xác nhận
      await tester.tap(find.byIcon(Icons.logout_rounded).first);
      await tester.pumpAndSettle();

      expect(find.text('Xác nhận đăng xuất'), findsOneWidget);
      expect(
        find.text(
          'Bạn có chắc chắn muốn đăng xuất khỏi tài khoản hiện tại không?',
        ),
        findsOneWidget,
      );
      expect(find.text('Hủy'), findsOneWidget);
      expect(find.text('Đăng xuất'), findsWidgets);

      // Bấm 'Hủy' để đóng dialog
      await tester.tap(find.text('Hủy'));
      await tester.pumpAndSettle();

      expect(find.text('Xác nhận đăng xuất'), findsNothing);
    },
  );

  testWidgets(
    'Role student displays AI, personal topics, plans, and profile in sidebar',
    (WidgetTester tester) async {
      setupDesktopViewport(tester);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const HomeScreen(
            initialProfile: {
              'id': 'test-student-id',
              'full_name': 'Sinh Viên A',
              'role': 'student',
            },
          ),
        ),
      );

      final sidebar = find.byType(ListView);
      expect(
        find.descendant(of: sidebar, matching: find.text('Tổng quan')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sidebar, matching: find.text('Kho đồ án')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sidebar, matching: find.text('AI gợi ý')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sidebar, matching: find.text('Đề tài cá nhân')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sidebar, matching: find.text('Kế hoạch')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sidebar, matching: find.text('Hồ sơ')),
        findsOneWidget,
      );

      // Ẩn các chức năng của lecturer/admin
      expect(
        find.descendant(of: sidebar, matching: find.text('Duyệt đề xuất')),
        findsNothing,
      );
      expect(
        find.descendant(of: sidebar, matching: find.text('Quản lý tài khoản')),
        findsNothing,
      );
    },
  );

  testWidgets(
    'Role lecturer displays warehouse read access, approval, and profile, hides student-specific modules',
    (WidgetTester tester) async {
      setupDesktopViewport(tester);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const HomeScreen(
            initialProfile: {
              'id': 'test-lecturer-id',
              'full_name': 'Giảng Viên B',
              'role': 'lecturer',
            },
          ),
        ),
      );

      final sidebar = find.byType(ListView);
      // Giảng viên có: Tổng quan, Kho đồ án (chỉ đọc), Duyệt đề xuất, Hồ sơ
      expect(
        find.descendant(of: sidebar, matching: find.text('Tổng quan')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sidebar, matching: find.text('Kho đồ án')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sidebar, matching: find.text('Duyệt đề xuất')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sidebar, matching: find.text('Hồ sơ')),
        findsOneWidget,
      );

      // Giảng viên KHÔNG có quyền CRUD kho đồ án và không có quản lý tài khoản
      expect(find.text('Quản lý kho đồ án'), findsNothing);
      expect(find.text('Quản lý tài khoản'), findsNothing);

      // Ẩn các module riêng của student
      expect(find.text('AI gợi ý'), findsNothing);
      expect(find.text('Đề tài cá nhân'), findsNothing);
      expect(find.text('Kế hoạch'), findsNothing);

      // Kiểm tra điều hướng kho đồ án của lecturer
      await tester.tap(find.byKey(const ValueKey('nav_item_1')));
      await tester.pumpAndSettle();
      expect(find.byType(ProjectRepositoryScreen), findsOneWidget);

      // Kiểm tra điều hướng duyệt đề xuất của lecturer
      await tester.tap(find.byKey(const ValueKey('nav_item_6')));
      await tester.pumpAndSettle();
      expect(find.byType(ProjectApprovalScreen), findsOneWidget);
    },
  );

  testWidgets(
    'Role admin displays warehouse management, two-level approval, account management, and profile',
    (WidgetTester tester) async {
      setupDesktopViewport(tester);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const HomeScreen(
            initialProfile: {
              'id': 'test-admin-id',
              'full_name': 'Quản Trị Viên C',
              'role': 'admin',
            },
          ),
        ),
      );

      final sidebar = find.byType(ListView);
      // Admin có: Tổng quan, Quản lý kho đồ án, Duyệt đề xuất, Quản lý tài khoản, Hồ sơ
      expect(
        find.descendant(of: sidebar, matching: find.text('Tổng quan')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sidebar, matching: find.text('Quản lý kho đồ án')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sidebar, matching: find.text('Duyệt đề xuất')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sidebar, matching: find.text('Quản lý tài khoản')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sidebar, matching: find.text('Hồ sơ')),
        findsOneWidget,
      );

      // Ẩn các module riêng của student
      expect(find.text('AI gợi ý'), findsNothing);
      expect(find.text('Đề tài cá nhân'), findsNothing);
      expect(find.text('Kế hoạch'), findsNothing);

      // Kiểm tra điều hướng quản lý tài khoản
      await tester.tap(find.byKey(const ValueKey('nav_item_7')));
      await tester.pumpAndSettle();
      expect(find.byType(ManageAccountsScreen), findsOneWidget);
    },
  );

  testWidgets(
    'Undetermined role does not display student-specific or admin modules',
    (WidgetTester tester) async {
      setupDesktopViewport(tester);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const HomeScreen(initialProfile: null),
        ),
      );

      final sidebar = find.byType(ListView);
      expect(
        find.descendant(of: sidebar, matching: find.text('Tổng quan')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sidebar, matching: find.text('Hồ sơ')),
        findsOneWidget,
      );

      // Không hiển thị các module quyền hạn
      expect(find.byKey(const ValueKey('nav_item_1')), findsNothing);
      expect(find.byKey(const ValueKey('nav_item_2')), findsNothing);
      expect(find.byKey(const ValueKey('nav_item_3')), findsNothing);
      expect(find.byKey(const ValueKey('nav_item_4')), findsNothing);
      expect(find.byKey(const ValueKey('nav_item_6')), findsNothing);
      expect(find.byKey(const ValueKey('nav_item_7')), findsNothing);
    },
  );

  testWidgets('Invalid role only allows access to Overview and Profile', (
    WidgetTester tester,
  ) async {
    setupDesktopViewport(tester);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const HomeScreen(
          initialProfile: {
            'id': 'test-invalid-id',
            'full_name': '',
            'role': 'guest_unknown',
          },
        ),
      ),
    );

    // Xử lý full_name rỗng hiển thị fallback Người dùng
    expect(find.textContaining('Xin chào, Người dùng'), findsOneWidget);

    final sidebar = find.byType(ListView);
    expect(
      find.descendant(of: sidebar, matching: find.text('Tổng quan')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: sidebar, matching: find.text('Hồ sơ')),
      findsOneWidget,
    );

    // Chỉ có Tổng quan và Hồ sơ, không có các module khác
    expect(find.byKey(const ValueKey('nav_item_1')), findsNothing);
    expect(find.byKey(const ValueKey('nav_item_2')), findsNothing);
    expect(find.byKey(const ValueKey('nav_item_3')), findsNothing);
    expect(find.byKey(const ValueKey('nav_item_4')), findsNothing);
    expect(find.byKey(const ValueKey('nav_item_6')), findsNothing);
    expect(find.byKey(const ValueKey('nav_item_7')), findsNothing);
  });
}
