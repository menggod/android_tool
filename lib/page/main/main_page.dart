import 'package:android_tool/page/android_log/android_log_page.dart';
import 'package:android_tool/page/aquarium/aquarium_mini_tank.dart';
import 'package:android_tool/page/aquarium/aquarium_page.dart';
import 'package:android_tool/page/common/base_page.dart';
import 'package:android_tool/page/feature_page/feature_page.dart';
import 'package:android_tool/page/flie_manager/file_manager_page.dart';
import 'package:android_tool/page/main/devices_model.dart';
import 'package:android_tool/page/net_log/net_log_page.dart';
import 'package:android_tool/theme/app_theme.dart';
import 'package:android_tool/widget/adb_setting_dialog.dart';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';

import 'main_view_model.dart';

class MainPage extends StatefulWidget {
  const MainPage({Key? key}) : super(key: key);

  @override
  _MainPageState createState() => _MainPageState();
}

class _MainPageState extends BasePage<MainPage, MainViewModel> {
  @override
  initState() {
    super.initState();
    viewModel.init();
  }

  @override
  Widget contentView(BuildContext context) {
    var select = context.watch<MainViewModel>().selectedIndex;
    return Row(
      children: <Widget>[
        _sidebarView(context),
        Expanded(
          child: DropTarget(
            onDragDone: (details) {
              viewModel.onDragDone(details);
            },
            child: Container(
              color: AppColors.background,
              child: buildContent(select),
            ),
          ),
        ),
      ],
    );
  }

  Widget _sidebarView(BuildContext context) {
    return Container(
      width: 232,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          right: BorderSide(color: AppColors.border),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 18),
          _brandView(),
          const SizedBox(height: 18),
          devicesView(),
          const SizedBox(height: 14),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Divider(height: 1),
          ),
          const SizedBox(height: 12),
          _navGroupLabel("功能"),
          _navItem("images/ic_quick_future.svg", "快捷功能", 1),
          _navItem("images/ic_folder.svg", "文件管理", 2),
          _navItem("images/ic_log.svg", "LogCat", 3),
          _navItem("images/ic_net_log.svg", "网络日志", 4),
          const SizedBox(height: 16),
          _navGroupLabel("陪伴"),
          _navItem("images/ic_aquarium.svg", "浮光鱼缸", 6),
          _navGroupLabel("系统"),
          _navItem("images/ic_settings.svg", "设置", 5),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
            child: AquariumMiniTank(
              paused: viewModel.selectedIndex == 6,
              onTap: () {
                viewModel.onLeftItemClick(6);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _brandView() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Image.asset("images/app_icon.png"),
          ),
          const SizedBox(width: 10),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Android ADB Tool",
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              SizedBox(height: 2),
              Text(
                "设备调试工具箱",
                style: TextStyle(fontSize: 11, color: AppColors.textHint),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _navGroupLabel(String label) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(26, 4, 16, 6),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: AppColors.textHint,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _navItem(String image, String name, int index) {
    return _SideNavItem(
      image: image,
      name: name,
      index: index,
      selectedIndex: viewModel.selectedIndex,
      onTap: () {
        viewModel.onLeftItemClick(index);
      },
    );
  }

  Widget buildContent(int value) {
    // if (value == 0) {
    //   return DevicesInfoPage(
    //     deviceId: viewModel.deviceId,
    //     packageName: viewModel.packageName,
    //   );
    // } else
    if (value == 1) {
      return FeaturePage(
        deviceId: viewModel.deviceId,
      );
    } else if (value == 2) {
      return FileManagerPage(viewModel.deviceId);
    } else if (value == 3) {
      return AndroidLogPage(deviceId: viewModel.deviceId);
    } else if (value == 4) {
      return NetLogPage(deviceId: viewModel.deviceId);
    } else if (value == 5) {
      return AdbSettingDialog(viewModel.adbPath);
    } else if (value == 6) {
      return AquariumPage(
        onExit: () {
          viewModel.onLeftItemClick(1);
        },
      );
    } else {
      return Container();
    }
  }

  Widget devicesView() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Selector<MainViewModel, DevicesModel?>(
        selector: (context, viewModel) => viewModel.device,
        builder: (context, device, child) {
          final statusColor = device == null
              ? AppColors.textHint
              : (device.isReady ? AppColors.success : AppColors.warning);
          return MouseRegion(
            cursor: SystemMouseCursors.click,
            child: InkWell(
              borderRadius: AppRadius.rMd,
              onTap: () {
                viewModel.devicesSelect(context);
              },
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: AppRadius.rMd,
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.phone_android_rounded,
                        size: 19,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            device?.displayName ?? "未连接设备",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: statusColor,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  device?.subtitle ?? "点击选择设备",
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.unfold_more_rounded,
                      size: 16,
                      color: AppColors.textHint,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  createViewModel() {
    return MainViewModel(context);
  }
}

class _SideNavItem extends StatefulWidget {
  final String image;
  final String name;
  final int index;
  final int selectedIndex;
  final VoidCallback onTap;

  const _SideNavItem({
    Key? key,
    required this.image,
    required this.name,
    required this.index,
    required this.selectedIndex,
    required this.onTap,
  }) : super(key: key);

  @override
  State<_SideNavItem> createState() => _SideNavItemState();
}

class _SideNavItemState extends State<_SideNavItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final selected = widget.index == widget.selectedIndex;
    final Color background = selected
        ? AppColors.primarySoft
        : (_hovered ? const Color(0xFFF1F4F9) : Colors.transparent);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOut,
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: background,
            borderRadius: AppRadius.rMd,
          ),
          child: Row(
            children: [
              SvgPicture.asset(
                widget.image,
                width: 19,
                height: 19,
              ),
              const SizedBox(width: 10),
              Text(
                widget.name,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected ? AppColors.primary : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
