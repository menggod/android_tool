import 'package:android_tool/page/common/app.dart';
import 'package:android_tool/theme/app_theme.dart';
import 'package:android_tool/widget/app_card.dart';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:process_run/shell_run.dart';
import 'package:provider/provider.dart';

class AdbSettingDialog extends StatefulWidget {
  final String adbPath;

  const AdbSettingDialog(this.adbPath, {Key? key}) : super(key: key);

  @override
  State<AdbSettingDialog> createState() => _AdbSettingDialogState();
}

class _AdbSettingDialogState extends State<AdbSettingDialog> {
  final AdbSettingController controller = AdbSettingController();

  @override
  void initState() {
    super.initState();
    controller.textController.text = widget.adbPath;
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: controller,
      builder: (context, child) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionTitle("ADB 设置"),
                    const SizedBox(height: 6),
                    const Text(
                      "用于执行所有 adb 命令的可执行文件路径，留空时会自动探测系统 adb。",
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      "ADB 路径",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 38,
                            child: TextField(
                              controller: controller.textController,
                              decoration: InputDecoration(
                                hintText: "请输入或选择 ADB 路径",
                                suffixIcon: IconButton(
                                  tooltip: "选择文件",
                                  icon: const Icon(
                                    Icons.folder_open_rounded,
                                    size: 18,
                                    color: AppColors.textSecondary,
                                  ),
                                  onPressed: () async {
                                    final typeGroup =
                                        XTypeGroup(label: 'adb', extensions: []);
                                    final file = await openFile(
                                        acceptedTypeGroups: [typeGroup]);
                                    if (file != null) {
                                      controller.textController.text =
                                          file.path;
                                    }
                                  },
                                ),
                              ),
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          height: 38,
                          child: OutlinedButton.icon(
                            onPressed: () {
                              controller.testAdb();
                            },
                            icon: const Icon(Icons.fact_check_outlined, size: 16),
                            label: const Text("测试"),
                          ),
                        ),
                      ],
                    ),
                    Consumer<AdbSettingController>(
                      builder: (context, value, child) {
                        if (value.resultText.isEmpty) {
                          return const SizedBox(height: 4);
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: value.resultColor.withOpacity(0.08),
                              borderRadius: AppRadius.rMd,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  value.resultColor == AppColors.success
                                      ? Icons.check_circle_outline_rounded
                                      : Icons.error_outline_rounded,
                                  size: 16,
                                  color: value.resultColor,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: SelectableText(
                                    value.resultText,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: value.resultColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () async {
                          await controller.save(context);
                        },
                        icon: const Icon(Icons.save_outlined, size: 17),
                        label: const Text("保存设置"),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              DottedBorder(
                borderType: BorderType.RRect,
                radius: const Radius.circular(14),
                color: AppColors.borderStrong,
                dashPattern: const [4, 3],
                strokeWidth: 1,
                child: ClipRRect(
                  borderRadius: const BorderRadius.all(Radius.circular(14)),
                  child: DropTarget(
                    onDragDone: (details) async {
                      if (details.files.isEmpty) return;
                      var path = details.files.first.path;
                      path = path.isEmpty
                          ? controller.textController.text
                          : path;
                      controller.textController.text = path;
                    },
                    child: Container(
                      width: double.infinity,
                      height: 140,
                      color: const Color(0xFFF8FAFC),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.upload_file_outlined,
                            color: AppColors.textHint,
                            size: 30,
                          ),
                          SizedBox(height: 8),
                          Text(
                            "将 ADB 可执行文件拖拽到此处",
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            "也可以在上方输入或选择路径",
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.textHint,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class AdbSettingController extends ChangeNotifier {
  final TextEditingController textController = TextEditingController();

  String resultText = "";
  Color resultColor = AppColors.textHint;

  Future<bool> testAdb() async {
    if (textController.text.trim().isEmpty) {
      resultText = "请先选择或输入ADB路径";
      resultColor = AppColors.danger;
      notifyListeners();
      return false;
    }
    try {
      var result = await Shell().runExecutableArguments(
          textController.text.trim(), ["version"]);
      if (result.exitCode != 0 || result.outLines.isEmpty) {
        resultText = "请确认ADB路径是否正确";
        resultColor = AppColors.danger;
        notifyListeners();
        return false;
      }
      resultText = result.outText;
      resultColor = AppColors.success;
      notifyListeners();
      return true;
    } catch (e) {
      resultText = "请确认ADB路径是否正确";
      resultColor = AppColors.danger;
      notifyListeners();
      return false;
    }
  }

  Future<void> save(BuildContext context) async {
    if (await testAdb()) {
      await App().setAdbPath(textController.text.trim());
      resultText = "ADB 路径已保存";
      resultColor = AppColors.success;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    textController.dispose();
    super.dispose();
  }
}
