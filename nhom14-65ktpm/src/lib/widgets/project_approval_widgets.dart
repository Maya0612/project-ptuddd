import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

/// Badge trạng thái dùng chung cho quy trình xét duyệt hai cấp và kho đồ án.
class ProposalStatusBadge extends StatelessWidget {
  const ProposalStatusBadge({
    super.key,
    required this.status,
    this.labelOverride,
    this.compact = true,
  });

  final String status;
  final String? labelOverride;
  final bool compact;

  static (String label, Color color) resolveStyle(String status) {
    return switch (status) {
      'pending_lecturer' => ('Chờ GV duyệt', AppColors.warning),
      'pending_admin' => ('Chờ Admin duyệt', Color(0xFF0284C7)),
      'approved' => ('Đã duyệt', AppColors.success),
      'published' => ('Đã công bố', AppColors.success),
      'rejected_lecturer' => ('GV từ chối', AppColors.danger),
      'rejected_admin' => ('Admin từ chối', AppColors.danger),
      'rejected' => ('Từ chối', AppColors.danger),
      _ => ('Chờ duyệt', AppColors.warning),
    };
  }

  @override
  Widget build(BuildContext context) {
    final (defaultLabel, color) = resolveStyle(status);
    final label = labelOverride ?? defaultLabel;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 12,
        vertical: compact ? 4 : 5,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: compact ? 12 : 12.5,
          fontWeight: compact ? FontWeight.w600 : FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

/// Cặp nút "Đồng ý" / "Từ chối" hiển thị trong cột Thao tác khi đang chờ duyệt.
class ApprovalActionButtons extends StatelessWidget {
  const ApprovalActionButtons({
    super.key,
    required this.isReviewing,
    required this.onApprove,
    required this.onReject,
  });

  final bool isReviewing;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    if (isReviewing) {
      return const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: AppColors.primary,
        ),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 6,
      alignment: WrapAlignment.center,
      children: [
        FilledButton(
          onPressed: onApprove,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.success,
            foregroundColor: AppColors.textLight,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            minimumSize: const Size(0, 34),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            textStyle: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          child: const Text('Đồng ý'),
        ),
        FilledButton(
          onPressed: onReject,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.danger,
            foregroundColor: AppColors.textLight,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            minimumSize: const Size(0, 34),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            textStyle: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          child: const Text('Từ chối'),
        ),
      ],
    );
  }
}

/// Dialog xác nhận đồng ý xét duyệt đề tài (Cấp 1 hoặc Cấp 2).
Future<bool> showApproveProposalDialog(
  BuildContext context, {
  required String title,
  required bool isLevel1,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(
        isLevel1 ? 'Xác nhận duyệt (Cấp 1)' : 'Xác nhận duyệt (Cấp 2)',
      ),
      content: Text(
        isLevel1
            ? 'Xác nhận đồng ý đề tài "$title" và chuyển lên Admin xét duyệt?'
            : 'Xác nhận phê duyệt đề tài "$title"?',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Hủy'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.success,
            foregroundColor: AppColors.textLight,
          ),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text('Đồng ý'),
        ),
      ],
    ),
  );

  return confirmed == true;
}

/// Dialog bắt buộc nhập lý do từ chối đề xuất. Trả về chuỗi lý do hoặc `null` nếu hủy.
Future<String?> showRejectReasonDialog(
  BuildContext context, {
  required String title,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _RejectReasonDialog(title: title),
  );
}

class _RejectReasonDialog extends StatefulWidget {
  const _RejectReasonDialog({required this.title});

  final String title;

  @override
  State<_RejectReasonDialog> createState() => _RejectReasonDialogState();
}

class _RejectReasonDialogState extends State<_RejectReasonDialog> {
  final TextEditingController _reasonController = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Từ chối đề xuất đề tài'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Đề tài: "${widget.title}"',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _reasonController,
                  autofocus: true,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Lý do từ chối *',
                    hintText:
                        'Nhập lý do cụ thể để sinh viên chỉnh sửa và gửi lại...',
                    alignLabelWithHint: true,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Vui lòng nhập lý do từ chối';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text('Hủy'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.danger,
            foregroundColor: AppColors.textLight,
          ),
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            Navigator.of(context).pop(_reasonController.text.trim());
          },
          child: const Text('Xác nhận từ chối'),
        ),
      ],
    );
  }
}
