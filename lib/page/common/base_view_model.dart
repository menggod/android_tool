import 'dart:convert';
import 'dart:io';

import 'package:android_tool/page/common/app.dart';
import 'package:android_tool/widget/confirm_dialog.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:process_run/shell_run.dart';

import '../../widget/result_dialog.dart';

class BaseViewModel extends ChangeNotifier {
  String? get userHome =>
      Platform.environment['HOME'] ?? Platform.environment['USERPROFILE'];

  late Shell shell;

  BuildContext context;

  var adbPath = "";

  bool _isLoading = false;

  bool get isLoading => _isLoading;

  String loadingText = "";

  void setLoading(bool isLoading, {String? text}) {
    _isLoading = isLoading;
    loadingText = text ?? "";
    notifyListeners();
  }

  BaseViewModel(this.context) {
    shell = Shell(
      workingDirectory: userHome,
      environment: Platform.environment,
      throwOnError: false,
      stderrEncoding: const Utf8Codec(),
      stdoutEncoding: const Utf8Codec(),
    );
  }

  Future<ProcessResult?> exec(
    String executable,
    List<String> arguments, {
    String loadingText = "执行中...",
    void Function(Process process)? onProcess,
  }) async {
    setLoading(true, text: loadingText);
    try {
      return await shell.runExecutableArguments(executable, arguments,
          onProcess: onProcess);
    } catch (e) {
      print(e);
      return null;
    } finally {
      setLoading(false, text: "");
    }
  }

  Future<ProcessResult?> execAdb(List<String> arguments,
      {void Function(Process process)? onProcess}) async {
    if (adbPath.isEmpty) {
      showResultDialog(
        title: "ADB没有找到",
        content: "请配置ADB环境变量",
      );
      return null;
    }
    return await exec(adbPath, arguments, onProcess: onProcess);
  }

  static final RegExp _installDowngradePattern = RegExp(
    r'INSTALL_FAILED_VERSION_DOWNGRADE|INSTALL_FAILED_PERMISSION_MODEL_DOWNGRADE',
    caseSensitive: false,
  );
  static final RegExp _installSignaturePattern = RegExp(
    r'INSTALL_FAILED_UPDATE_INCOMPATIBLE|signatures do not match',
    caseSensitive: false,
  );
  static final RegExp _installPackagePattern =
      RegExp(r'(?:Package|package)\s+([A-Za-z0-9_.]+)');

  /// 获取设备 API Level（Android 版本号，如 33）
  Future<int> getDeviceApiLevel(String deviceId) async {
    var result = await execAdb([
      '-s',
      deviceId,
      'shell',
      'getprop',
      'ro.build.version.sdk',
    ]);
    if (result == null) {
      return 0;
    }
    return int.tryParse(result.stdout.toString().trim()) ?? 0;
  }

  Future<ProcessResult?> _runInstall(
      String deviceId, String path, List<String> extraArgs) async {
    return await execAdb([
      '-s',
      deviceId,
      'install',
      '-r',
      ...extraArgs,
      path,
    ]);
  }

  String _resultText(ProcessResult? result) {
    if (result == null) {
      return "";
    }
    return "${result.stdout ?? ""}\n${result.stderr ?? ""}".trim();
  }

  bool _isInstallSuccess(ProcessResult? result, String text) {
    return result != null &&
        result.exitCode == 0 &&
        text.toLowerCase().contains("success");
  }

  /// 安装apk
  Future<void> installApk(String deviceId, String path) async {
    if (path.isEmpty) {
      return;
    }
    var apiLevel = await getDeviceApiLevel(deviceId);
    ProcessResult? result;
    if (apiLevel >= 30) {
      // Android 11+ 支持增量安装：只传输 APK 中变化的块
      result = await _runInstall(deviceId, path, ['--fastdeploy']);
      if (!_isInstallSuccess(result, _resultText(result))) {
        result = await _runInstall(deviceId, path, []);
      }
    } else {
      result = await _runInstall(deviceId, path, []);
    }
    var text = _resultText(result);
    if (_isInstallSuccess(result, text)) {
      App().eventBus.fire("refresh");
      showResultDialog(
        title: "提示",
        content: "安装成功",
      );
      return;
    }
    // 设备上已装版本更高时系统会拒绝安装，加 -d 可降级安装并保留数据
    if (_installDowngradePattern.hasMatch(text)) {
      result = await _runInstall(deviceId, path, ['-d']);
      text = _resultText(result);
      if (_isInstallSuccess(result, text)) {
        App().eventBus.fire("refresh");
        showResultDialog(
          title: "提示",
          content: "已降级安装成功（保留应用数据）",
        );
        return;
      }
    }
    // 签名不一致只能卸载重装；adb 的失败信息里通常带有实际包名
    if (_installSignaturePattern.hasMatch(text)) {
      final package =
          _installPackagePattern.firstMatch(text)?.group(1) ?? "";
      if (package.isNotEmpty) {
        final confirm = await showDialog<bool>(
          context: context,
          builder: (BuildContext context) {
            return ConfirmDialog(
              title: "签名不一致",
              content:
                  "设备上已安装的 $package 签名与当前 APK 不一致，需要先卸载再重装（应用数据会被清除）。是否继续？",
            );
          },
        );
        if (confirm != true) {
          return;
        }
        await execAdb(['-s', deviceId, 'uninstall', package]);
        result = await _runInstall(deviceId, path, []);
        text = _resultText(result);
        if (_isInstallSuccess(result, text)) {
          App().eventBus.fire("refresh");
          showResultDialog(
            title: "提示",
            content: "安装成功",
          );
          return;
        }
      }
    }
    showResultDialog(
      title: "安装失败",
      content: text.isEmpty ? "未知错误" : text,
    );
  }

  /// 弹出提示框
  void showResultDialog({String? title, String? content, bool? isSuccess}) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return ResultDialog(
          title: title,
          content: content,
          isSuccess: isSuccess,
        );
      },
    );
  }

  /// 弹出apk安装提示
  Future<bool?> showInstallApkDialog(String deviceId, XFile file) async {
   return await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return ConfirmDialog(
          title: "提示",
          content: "是否安装${file.name}？",
          onConfirm: () {
            installApk(
              deviceId,
              file.path,
            );
          },
        );
      },
    );
  }

  /// 弹出提示框
  Future<bool?> showTipsDialog(String content) async {
   return await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return ConfirmDialog(
          title: "提示",
          content: content,
        );
      },
    );
  }
}
