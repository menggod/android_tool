import 'package:android_tool/page/common/base_page.dart';
import 'package:android_tool/page/common/icon_font.dart';
import 'package:android_tool/page/feature_page/feature_view_model.dart';
import 'package:android_tool/theme/app_theme.dart';
import 'package:android_tool/widget/app_card.dart';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class FeaturePage extends StatefulWidget {
  final String deviceId;

  const FeaturePage({
    Key? key,
    required this.deviceId,
  }) : super(key: key);

  @override
  _FeaturePageState createState() => _FeaturePageState();
}

class _FeaturePageState extends BasePage<FeaturePage, FeatureViewModel> {
  @override
  void initState() {
    super.initState();
    viewModel.init();
  }

  @override
  Widget contentView(BuildContext context) {
    return DropTarget(
      onDragDone: (details) {
        viewModel.onDragDone(details);
      },
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _featureCardView(
              title: "常用功能",
              children: [
                _row([
                  buttonView(IconFont.install, "安装应用", () {
                    viewModel.install();
                  }),
                  buttonView(IconFont.input, "输入文本", () {
                    viewModel.inputText();
                  }),
                  buttonView(IconFont.screenshot, "截图保存到电脑", () {
                    viewModel.screenshot();
                  }),
                  buttonView(IconFont.currentActivity, "查看当前Activity", () {
                    viewModel.getForegroundActivity();
                  }),
                ]),
              ],
            ),
            _featureCardView(
              title: "应用相关",
              trailing: _packageNameView(context),
              children: [
                _row([
                  buttonView(IconFont.uninstall, "卸载应用", () {
                    viewModel.uninstallApk();
                  }),
                  buttonView(IconFont.start, "启动应用", () {
                    viewModel.startApp();
                  }),
                  buttonView(IconFont.stop, "停止运行", () {
                    viewModel.stopApp();
                  }),
                  buttonView(IconFont.rerun, "重启应用", () {
                    viewModel.restartApp();
                  }),
                ]),
                _row([
                  buttonView(IconFont.clean, "清除数据", () {
                    viewModel.clearAppData();
                  }),
                  buttonView(IconFont.cleanRerun, "清除数据并重启应用", () async {
                    await viewModel.clearAppData();
                    await viewModel.startApp();
                  }),
                  buttonView(IconFont.reset, "重置权限", () {
                    viewModel.resetAppPermission();
                  }),
                  buttonView(IconFont.resetRerun, "重置权限并重启应用", () async {
                    await viewModel.stopApp();
                    await viewModel.resetAppPermission();
                    await viewModel.startApp();
                  }),
                ]),
                _row([
                  buttonView(IconFont.authorize, "授权所有权限", () {
                    viewModel.grantAppPermission();
                  }),
                  buttonView(IconFont.apkPath, "查看应用安装路径", () {
                    viewModel.getAppInstallPath();
                  }),
                  buttonView(IconFont.save, "保存应用APK到电脑", () {
                    viewModel.saveAppApk();
                  }),
                  const Expanded(child: SizedBox()),
                ]),
              ],
            ),
            _featureCardView(
              title: "系统相关",
              children: [
                _row([
                  buttonView(IconFont.screenRecording, "开始录屏", () {
                    viewModel.recordScreen();
                  }),
                  buttonView(IconFont.stopRecording, "结束录屏保存到电脑", () {
                    viewModel.stopRecordAndSave();
                  }),
                  buttonView(IconFont.android, "查看AndroidId", () {
                    viewModel.getAndroidId();
                  }),
                  buttonView(IconFont.version, "查看系统版本", () {
                    viewModel.getDeviceVersion();
                  }),
                ]),
                _row([
                  buttonView(IconFont.ip, "查看IP地址", () {
                    viewModel.getDeviceIpAddress();
                  }),
                  buttonView(IconFont.macAddress, "查看Mac地址", () {
                    viewModel.getDeviceMac();
                  }),
                  buttonView(IconFont.restart, "重启手机", () {
                    viewModel.reboot();
                  }),
                  buttonView(IconFont.systemProperty, "查看系统属性", () {
                    viewModel.getSystemProperty();
                  }),
                ]),
              ],
            ),
            _featureCardView(
              title: "按键相关",
              children: [
                _row([
                  buttonView(IconFont.home, "HOME键", () {
                    viewModel.pressHome();
                  }),
                  buttonView(IconFont.back, "返回键", () {
                    viewModel.pressBack();
                  }),
                  buttonView(IconFont.menu, "菜单键", () {
                    viewModel.pressMenu();
                  }),
                  buttonView(IconFont.power, "电源键", () {
                    viewModel.pressPower();
                  }),
                ]),
                _row([
                  buttonView(IconFont.volumeUp, "增加音量", () {
                    viewModel.pressVolumeUp();
                  }),
                  buttonView(IconFont.volumeDown, "降低音量", () {
                    viewModel.pressVolumeDown();
                  }),
                  buttonView(IconFont.mute, "静音", () {
                    viewModel.pressVolumeMute();
                  }),
                  buttonView(IconFont.switchApp, "切换应用", () {
                    viewModel.pressSwitchApp();
                  }),
                ]),
                _row([
                  buttonView(IconFont.remoteControl, "遥控器", () {
                    viewModel.showRemoteControlDialog(context);
                  }),
                  buttonView(Icons.cast_connected, "投屏到电脑", () {
                    viewModel.mirrorScreen();
                  }),
                  const Expanded(child: SizedBox()),
                  const Expanded(child: SizedBox()),
                ]),
              ],
            ),
            _featureCardView(
              title: "屏幕输入",
              children: [
                _row([
                  buttonView(IconFont.swipeUp, "向上滑动", () {
                    viewModel.pressSwipeUp();
                  }),
                  buttonView(IconFont.swipeDown, "向下滑动", () {
                    viewModel.pressSwipeDown();
                  }),
                  buttonView(IconFont.swipeLeft, "向左滑动", () {
                    viewModel.pressSwipeLeft();
                  }),
                  buttonView(IconFont.swipeRight, "向右滑动", () {
                    viewModel.pressSwipeRight();
                  }),
                ]),
                _row([
                  buttonView(IconFont.click, "屏幕点击", () {
                    viewModel.pressScreen();
                  }),
                  const Expanded(child: SizedBox()),
                  const Expanded(child: SizedBox()),
                  const Expanded(child: SizedBox()),
                ]),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(List<Widget> children) {
    return Row(children: children);
  }

  Widget _featureCardView({
    required String title,
    required List<Widget> children,
    Widget? trailing,
  }) {
    return AppCard(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SectionTitle(title, color: viewModel.getColor(title)),
              if (trailing != null) ...[
                const Spacer(),
                trailing,
              ],
            ],
          ),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }

  Widget _packageNameView(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: () {
          viewModel.packageSelect(context);
        },
        child: Container(
          height: 30,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: AppColors.primarySoft,
            borderRadius: BorderRadius.circular(15),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.apps_rounded, size: 14, color: AppColors.primary),
              const SizedBox(width: 5),
              Selector<FeatureViewModel, String>(
                selector: (context, viewModel) => viewModel.packageName,
                builder: (context, packageName, child) {
                  return ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 220),
                    child: Text(
                      packageName.isEmpty ? "未选择调试应用" : packageName,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppColors.primary,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(width: 2),
              const Icon(
                Icons.expand_more_rounded,
                size: 16,
                color: AppColors.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buttonView(IconData icon, String title, Function() onPressed) {
    Color color = viewModel.getColor(title);
    return Expanded(
      child: Tooltip(
        message: title,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            hoverColor: color.withOpacity(0.06),
            onTap: onPressed,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      icon,
                      color: color,
                      size: 21,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 32,
                    child: Center(
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          height: 1.25,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  createViewModel() {
    return FeatureViewModel(
      context,
      widget.deviceId,
    );
  }
}
