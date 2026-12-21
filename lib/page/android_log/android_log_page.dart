import 'package:android_tool/page/android_log/android_log_view_model.dart';
import 'package:android_tool/page/common/base_page.dart';
import 'package:android_tool/theme/app_theme.dart';
import 'package:android_tool/widget/pop_up_menu_button.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_list_view/flutter_list_view.dart';
import 'package:provider/provider.dart';
import 'package:substring_highlight/substring_highlight.dart';

class AndroidLogPage extends StatefulWidget {
  final String deviceId;

  const AndroidLogPage({Key? key, required this.deviceId}) : super(key: key);

  @override
  State<AndroidLogPage> createState() => _AndroidLogPageState();
}

class _AndroidLogPageState
    extends BasePage<AndroidLogPage, AndroidLogViewModel> {
  @override
  void initState() {
    super.initState();
    viewModel.init();
  }

  @override
  Widget contentView(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              _label("筛选"),
              Expanded(
                child: SizedBox(
                  height: 34,
                  child: TextField(
                    controller: viewModel.filterController,
                    decoration: const InputDecoration(
                      hintText: "请输入需要筛选的内容",
                      prefixIcon: Icon(Icons.search_rounded,
                          size: 17, color: AppColors.textHint),
                      prefixIconConstraints:
                          BoxConstraints(minWidth: 32, minHeight: 32),
                    ),
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              _label("级别"),
              Container(
                height: 34,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: AppRadius.rMd,
                  border: Border.all(color: AppColors.border),
                ),
                child: PopUpMenuButton(
                  viewModel: viewModel.filterLevelViewModel,
                  menuTip: "选择筛选级别",
                ),
              ),
              const SizedBox(width: 12),
              _label("应用"),
              packageNameView(context),
              const SizedBox(width: 8),
              Selector<AndroidLogViewModel, bool>(
                selector: (context, viewModel) => viewModel.isFilterPackage,
                builder: (context, isFilter, child) {
                  return Checkbox(
                    value: isFilter,
                    onChanged: (value) {
                      viewModel.setFilterPackage(value ?? false);
                    },
                  );
                },
              ),
              _label("筛选应用"),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              _label("查找"),
              Expanded(
                child: SizedBox(
                  height: 34,
                  child: TextField(
                    controller: viewModel.findController,
                    decoration: const InputDecoration(
                      hintText: "请输入需要查找的内容",
                      prefixIcon: Icon(Icons.manage_search_rounded,
                          size: 17, color: AppColors.textHint),
                      prefixIconConstraints:
                          BoxConstraints(minWidth: 32, minHeight: 32),
                    ),
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton.icon(
                onPressed: () {
                  viewModel.findPrevious();
                },
                icon: const Icon(Icons.keyboard_arrow_up_rounded, size: 16),
                label: const Text("上一个"),
              ),
              const SizedBox(width: 6),
              OutlinedButton.icon(
                onPressed: () {
                  viewModel.findNext();
                },
                icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 16),
                label: const Text("下一个"),
              ),
              const SizedBox(width: 12),
              Selector<AndroidLogViewModel, bool>(
                selector: (context, viewModel) => viewModel.isCaseSensitive,
                builder: (context, isCaseSensitive, child) {
                  return Checkbox(
                    value: isCaseSensitive,
                    onChanged: (value) {
                      viewModel.setCaseSensitive(value ?? false);
                    },
                  );
                },
              ),
              _label("区分大小写"),
              const SizedBox(width: 8),
              Selector<AndroidLogViewModel, bool>(
                selector: (context, viewModel) => viewModel.isShowLast,
                builder: (context, isShowLast, child) {
                  return Checkbox(
                    value: isShowLast,
                    onChanged: (value) {
                      viewModel.setShowLast(value ?? true);
                    },
                  );
                },
              ),
              _label("显示最新"),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: () {
                  viewModel.clearLog();
                },
                icon: const Icon(Icons.delete_outline_rounded, size: 16),
                label: const Text("清除"),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _buildLogContentView(),
        const SizedBox(height: 14),
      ],
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Text(
        text,
        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
      ),
    );
  }

  Expanded _buildLogContentView() {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: AppRadius.rLg,
          border: Border.all(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Consumer<AndroidLogViewModel>(
          builder: (context, viewModel, child) {
            if (viewModel.logList.isEmpty) {
              return const Center(
                child: Text(
                  "暂无日志",
                  style: TextStyle(fontSize: 13, color: AppColors.textHint),
                ),
              );
            }
            return FlutterListView(
              controller: viewModel.scrollController,
              delegate: FlutterListViewDelegate(
                (context, index) {
                  var log = viewModel.logList[index];
                  Color textColor = viewModel.getLogColor(log);
                  return Listener(
                    onPointerDown: (event) {
                      if (event.kind == PointerDeviceKind.mouse &&
                          event.buttons == kSecondaryMouseButton) {
                        viewModel.copyLog(log);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          vertical: 3, horizontal: 14),
                      child: SubstringHighlight(
                        text: log,
                        textStyle: TextStyle(
                          color: textColor,
                          fontSize: 12,
                          fontFamily: "Menlo",
                          height: 1.4,
                        ),
                        textStyleHighlight: TextStyle(
                          color: viewModel.findIndex == index
                              ? Colors.white
                              : textColor,
                          backgroundColor: viewModel.findIndex == index
                              ? Colors.red
                              : Colors.yellowAccent,
                          fontWeight: viewModel.findIndex == index
                              ? FontWeight.bold
                              : null,
                        ),
                        caseSensitive: viewModel.isCaseSensitive,
                        term: viewModel.findController.text,
                      ),
                    ),
                  );
                },
                childCount: viewModel.logList.length,
              ),
            );
          },
        ),
      ),
    );
  }

  Widget packageNameView(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: InkWell(
        borderRadius: AppRadius.rMd,
        onTap: () {
          viewModel.selectPackageName(context);
        },
        child: Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: AppRadius.rMd,
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.apps_rounded,
                  size: 14, color: AppColors.textSecondary),
              const SizedBox(width: 6),
              Selector<AndroidLogViewModel, String>(
                selector: (context, viewModel) => viewModel.packageName,
                builder: (context, packageName, child) {
                  return ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 200),
                    child: Text(
                      packageName.isEmpty ? "未选择应用" : packageName,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(width: 2),
              const Icon(Icons.expand_more_rounded,
                  size: 16, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }

  @override
  createViewModel() {
    return AndroidLogViewModel(
      context,
      widget.deviceId,
    );
  }

  @override
  void dispose() {
    super.dispose();
    viewModel.kill();
    viewModel.scrollController.dispose();
  }
}
