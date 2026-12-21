import 'package:android_tool/theme/app_theme.dart';
import 'package:flutter/material.dart';

class InputDialog extends StatelessWidget {
  final String? title;
  final String? hintText;

  final TextEditingController _controller = TextEditingController();

  InputDialog({Key? key, this.title, this.hintText}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(title ?? "输入"),
      content: SizedBox(
        width: 360,
        child: TextField(
          autofocus: true,
          controller: _controller,
          decoration: InputDecoration(hintText: hintText),
          style: const TextStyle(fontSize: 13),
          onSubmitted: (String value) {
            Navigator.of(context).pop(value);
          },
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      actions: <Widget>[
        TextButton(
          style: TextButton.styleFrom(
            foregroundColor: AppColors.textSecondary,
          ),
          onPressed: () {
            Navigator.of(context).pop();
          },
          child: const Text("取消"),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 34),
            padding: const EdgeInsets.symmetric(horizontal: 16),
          ),
          onPressed: () {
            Navigator.of(context).pop(_controller.text);
          },
          child: const Text("确定"),
        ),
      ],
    );
  }
}
