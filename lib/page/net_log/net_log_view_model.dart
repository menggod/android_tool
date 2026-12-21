import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:android_tool/page/common/app.dart';
import 'package:android_tool/page/common/base_view_model.dart';
import 'package:android_tool/page/net_log/net_log_parser.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 网络日志：从 adb logcat 实时抓取结构化请求日志并解析成记录。
class NetLogViewModel extends BaseViewModel {
  static const String logTagKey = 'netLogTag';
  static const String defaultTag = 'CommonApiHelper';
  static const int maxRecords = 200;

  String deviceId;

  String tag = defaultTag;

  TextEditingController tagController = TextEditingController(text: defaultTag);
  TextEditingController searchController = TextEditingController();

  /// 最新记录在最前面
  List<NetLogRecord> records = [];

  NetLogRecord? selected;

  bool isCapturing = false;

  String searchText = '';
  bool onlyFailed = false;

  Process? _process;
  StreamSubscription<String>? _stdoutSubscription;
  StreamSubscription<String>? _stderrSubscription;
  StreamSubscription<DeviceIdEvent>? _deviceSubscription;
  StreamSubscription<AdbPathEvent>? _adbSubscription;
  Timer? _flushTimer;
  NetLogParser? _parser;
  bool _disposed = false;

  NetLogViewModel(
    BuildContext context,
    this.deviceId,
  ) : super(context) {
    _deviceSubscription = App().eventBus.on<DeviceIdEvent>().listen((event) async {
      if (event.deviceId == deviceId) return;
      final wasCapturing = isCapturing;
      await stopCapture();
      deviceId = event.deviceId;
      if (wasCapturing && deviceId.isNotEmpty) {
        await startCapture();
      } else {
        _notify();
      }
    });
    _adbSubscription = App().eventBus.on<AdbPathEvent>().listen((event) async {
      final wasCapturing = isCapturing;
      await stopCapture();
      adbPath = event.path;
      if (wasCapturing && deviceId.isNotEmpty) {
        await startCapture();
      } else {
        _notify();
      }
    });
    searchController.addListener(() {
      searchText = searchController.text;
      _notify();
    });
  }

  Future<void> init() async {
    adbPath = await App().getAdbPath();
    final preferences = await SharedPreferences.getInstance();
    var savedTag = preferences.getString(logTagKey);
    if (savedTag == null || savedTag.trim().isEmpty) {
      savedTag = defaultTag;
    }
    tag = savedTag.trim();
    tagController.text = tag;
    _notify();
  }

  /// 应用新的抓取 TAG；正在抓取时自动重启 logcat。
  Future<void> applyTag() async {
    var value = tagController.text.trim();
    if (value.isEmpty) {
      value = defaultTag;
      tagController.text = value;
    }
    if (value == tag) {
      return;
    }
    tag = value;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(logTagKey, tag);
    if (isCapturing) {
      await stopCapture();
      await startCapture();
    } else {
      _notify();
    }
  }

  /// 开始抓取
  Future<void> startCapture() async {
    if (isCapturing) {
      return;
    }
    if (deviceId.isEmpty) {
      showResultDialog(title: "提示", content: "未连接设备");
      return;
    }
    if (adbPath.isEmpty) {
      showResultDialog(title: "ADB没有找到", content: "请配置ADB环境变量");
      return;
    }
    await stopCapture();
    _parser = NetLogParser(tag, _onRecord);
    try {
      final process = await Process.start(
        adbPath,
        ['-s', deviceId, 'logcat', '-s', '$tag:V'],
      );
      _process = process;
      isCapturing = true;
      _notify();
      _stdoutSubscription = process.stdout
          .transform(const Utf8Decoder(allowMalformed: true))
          .transform(const LineSplitter())
          .listen(_onStdoutLine);
      _stderrSubscription = process.stderr
          .transform(const Utf8Decoder(allowMalformed: true))
          .listen((_) {});
      _flushTimer = Timer.periodic(const Duration(milliseconds: 400), (_) {
        _parser?.flushIfIdle();
      });
      process.exitCode.then((_) {
        if (_process == process) {
          _onProcessExit();
        }
      });
    } catch (e) {
      _parser = null;
      if (!_disposed) {
        showResultDialog(title: "启动抓取失败", content: e.toString());
      }
    }
  }

  void _onStdoutLine(String line) {
    _parser?.feed(line);
  }

  void _onProcessExit() {
    final parser = _parser;
    _parser = null;
    _process = null;
    _flushTimer?.cancel();
    _flushTimer = null;
    _stdoutSubscription?.cancel();
    _stdoutSubscription = null;
    _stderrSubscription?.cancel();
    _stderrSubscription = null;
    parser?.finish();
    if (isCapturing) {
      isCapturing = false;
    }
    _notify();
  }

  Future<void> stopCapture() async {
    final parser = _parser;
    final process = _process;
    _parser = null;
    _process = null;
    process?.kill();
    await _stdoutSubscription?.cancel();
    _stdoutSubscription = null;
    await _stderrSubscription?.cancel();
    _stderrSubscription = null;
    _flushTimer?.cancel();
    _flushTimer = null;
    parser?.finish();
    if (isCapturing) {
      isCapturing = false;
    }
    _notify();
  }

  void _onRecord(NetLogRecord record) {
    records.insert(0, record);
    if (records.length > maxRecords) {
      records.removeRange(maxRecords, records.length);
    }
    _notify();
  }

  /// 按搜索词和「只看失败」过滤后的记录
  List<NetLogRecord> get filteredRecords {
    var list = records;
    if (onlyFailed) {
      list = list.where((element) => element.status == 'error').toList();
    }
    final query = searchText.trim().toLowerCase();
    if (query.isNotEmpty) {
      list = list
          .where((element) =>
              element.url.toLowerCase().contains(query) ||
              element.path.toLowerCase().contains(query))
          .toList();
    }
    return list;
  }

  int get okCount =>
      records.where((element) => element.status == 'ok').length;

  int get errorCount =>
      records.where((element) => element.status == 'error').length;

  void setOnlyFailed(bool value) {
    onlyFailed = value;
    _notify();
  }

  void selectRecord(NetLogRecord? record) {
    selected = record;
    _notify();
  }

  void clearRecords() {
    records.clear();
    selected = null;
    _notify();
  }

  void copyText(String text) {
    Clipboard.setData(ClipboardData(text: text));
  }

  /// 拼接一条记录的全部内容，用于「复制全部」
  String buildAllText(NetLogRecord record) {
    return [
      "接口地址：[${record.method}] ${record.url}",
      "业务参数:",
      prettyJson(record.biz),
      "请求参数:",
      prettyJson(record.req),
      "响应数据:",
      prettyJson(record.resp),
    ].join("\n");
  }

  /// 同时复制接口地址、业务参数、请求参数、响应数据
  void copyAll(NetLogRecord record) {
    Clipboard.setData(ClipboardData(text: buildAllText(record)));
    if (!_disposed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("已复制接口、业务参数、请求参数、响应数据"),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  /// 导出所有记录为 JSON 文件
  Future<void> exportRecords() async {
    if (records.isEmpty) {
      showResultDialog(title: "提示", content: "当前没有可导出的记录");
      return;
    }
    final savePath = await getSavePath(
      suggestedName: 'netlog-${DateTime.now().millisecondsSinceEpoch}.json',
    );
    if (savePath == null || savePath.isEmpty) {
      return;
    }
    try {
      final payload =
          records.reversed.map((element) => element.toJson()).toList();
      await File(savePath)
          .writeAsString(const JsonEncoder.withIndent('  ').convert(payload));
      if (!_disposed) {
        showResultDialog(title: "提示", content: "已导出 ${payload.length} 条记录");
      }
    } catch (e) {
      if (!_disposed) {
        showResultDialog(title: "导出失败", content: e.toString());
      }
    }
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _deviceSubscription?.cancel();
    _adbSubscription?.cancel();
    final parser = _parser;
    _parser = null;
    _process?.kill();
    _process = null;
    _stdoutSubscription?.cancel();
    _stderrSubscription?.cancel();
    _flushTimer?.cancel();
    parser?.finish();
    tagController.dispose();
    searchController.dispose();
    super.dispose();
  }
}
