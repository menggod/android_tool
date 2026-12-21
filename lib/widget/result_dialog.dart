import 'package:android_tool/theme/app_theme.dart';
import 'package:flutter/material.dart';

class ResultDialog extends StatefulWidget {
  final String? title;
  final String? content;
  final bool? isSuccess;

  const ResultDialog({Key? key, this.title, this.content, this.isSuccess})
      : super(key: key);

  @override
  State<ResultDialog> createState() => _ResultDialogState();
}

class _ResultDialogState extends State<ResultDialog> {
  @override
  Widget build(BuildContext context) {
    final Widget contentWidget;
    if (widget.isSuccess != null) {
      final success = widget.isSuccess!;
      contentWidget = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            success
                ? Icons.check_circle_rounded
                : Icons.error_rounded,
            size: 22,
            color: success ? AppColors.success : AppColors.danger,
          ),
          const SizedBox(width: 8),
          Text(
            success ? "操作成功" : "操作失败",
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      );
    } else {
      contentWidget = SelectableText(
        widget.content ?? "",
        style: const TextStyle(
          fontSize: 13,
          height: 1.5,
          color: AppColors.textSecondary,
        ),
      );
    }
    return AlertDialog(
      title: Text(widget.title ?? "提示"),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420, maxHeight: 340),
        child: SingleChildScrollView(
          child: contentWidget,
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      actions: <Widget>[
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 34),
            padding: const EdgeInsets.symmetric(horizontal: 18),
          ),
          onPressed: () {
            Navigator.of(context).pop();
          },
          child: const Text("确定"),
        ),
      ],
    );
  }
}
