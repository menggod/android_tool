import 'package:android_tool/widget/list_filter_dialog.dart';

class DevicesModel extends ListFilterItem {
  String brand;
  String model;
  String id;

  /// adb devices 输出的设备状态：device / unauthorized / offline 等
  String state;
  String androidVersion;
  bool isEmulator;

  DevicesModel(
    this.brand,
    this.model,
    this.id, {
    this.state = "device",
    this.androidVersion = "",
    this.isEmulator = false,
  }) : super(_buildTitle(brand, model, id, state));

  static String _buildTitle(
      String brand, String model, String id, String state) {
    var title = [brand, model, id].where((e) => e.trim().isNotEmpty).join(" ");
    var label = stateLabelOf(state);
    if (label.isNotEmpty) {
      title = "$title [$label]";
    }
    return title;
  }

  static String stateLabelOf(String state) {
    switch (state) {
      case "device":
        return "";
      case "unauthorized":
        return "未授权";
      case "offline":
        return "离线";
      default:
        return state;
    }
  }

  bool get isReady => state == "device";

  String get stateLabel => stateLabelOf(state);

  /// 设备主名称（品牌 + 型号，缺失时退回序列号）
  String get displayName {
    final name = [brand, model].where((e) => e.trim().isNotEmpty).join(" ");
    return name.isEmpty ? id : name;
  }

  /// 侧边栏设备卡片副标题
  String get subtitle {
    if (state != "device") {
      if (state == "unauthorized") {
        return "未授权 · 请在手机上允许 USB 调试";
      }
      return "$stateLabel · $id";
    }
    final parts = <String>[];
    if (androidVersion.isNotEmpty) {
      parts.add("Android $androidVersion");
    }
    if (isEmulator) {
      parts.add("模拟器");
    }
    parts.add(id);
    return parts.join(" · ");
  }

  @override
  String get itemSubtitle => subtitle;
}
