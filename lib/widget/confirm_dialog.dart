import 'package:android_tool/theme/app_theme.dart';
import 'package:flutter/material.dart';

class ConfirmDialog extends StatelessWidget {
  final String? title;
  final String? content;
  final Function? onConfirm;

  const ConfirmDialog(
      {Key? key, this.title, this.content, this.onConfirm})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(title ?? "提示"),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: SingleChildScrollView(
          child: Text(
            content ?? "",
            style: const TextStyle(
              fontSize: 13,
              height: 1.5,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      actions: <Widget>[
        TextButton(
          style: TextButton.styleFrom(
            foregroundColor: AppColors.textSecondary,
          ),
          child: const Text("取消"),
          onPressed: () {
            Navigator.of(context).pop(false);
          },
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 34),
            padding: const EdgeInsets.symmetric(horizontal: 16),
          ),
          onPressed: () {
            onConfirm?.call();
            Navigator.of(context).pop(true);
          },
          child: const Text("确定"),
        ),
      ],
    );
  }
}
