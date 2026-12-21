import 'package:android_tool/page/common/package_help_mixin.dart';
import 'package:android_tool/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:selector_plus/selector_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ListFilterDialog<T extends ListFilterItem> extends StatefulWidget {
  final ListFilterController controller;

  final String? title;
  final String? tipText;
  final String? notFoundText;
  final bool isSelectApp;
  final Function()? refreshCallback;

  const ListFilterDialog({
    Key? key,
    required this.controller,
    this.title,
    this.tipText,
    this.notFoundText,
    this.isSelectApp = false,
    this.refreshCallback,
  }) : super(key: key);

  @override
  State<ListFilterDialog> createState() => _ListFilterDialogState<T>();
}

class _ListFilterDialogState<T extends ListFilterItem>
    extends State<ListFilterDialog> {
  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: widget.controller,
      builder: (context, value) {
        return Material(
          type: MaterialType.transparency,
          child: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 520),
              decoration: BoxDecoration(
                borderRadius: AppRadius.rXl,
                color: Colors.white,
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x240F172A),
                    blurRadius: 32,
                    offset: Offset(0, 12),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.title ?? "请选择调试的应用包名",
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () {
                          widget.refreshCallback?.call();
                        },
                        icon: const Icon(Icons.refresh_rounded, size: 15),
                        label: const Text("刷新"),
                        style: TextButton.styleFrom(
                          minimumSize: const Size(0, 30),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 36,
                    child: TextField(
                      controller: widget.controller.controller,
                      decoration: InputDecoration(
                        hintText: widget.tipText ?? '请输入筛选的包名',
                        prefixIcon: const Icon(Icons.search_rounded,
                            size: 17, color: AppColors.textHint),
                        prefixIconConstraints:
                            const BoxConstraints(minWidth: 34, minHeight: 34),
                      ),
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SelectorListPlus<ListFilterController, ListFilterItem>(
                    builder: (context, value, child) {
                      return SizedBox(
                        height: MediaQuery.of(context).size.height * 0.5,
                        child: value.isEmpty
                            ? Center(
                                child: Text(
                                  widget.notFoundText ?? "未找到相关包名的应用",
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textHint,
                                  ),
                                ),
                              )
                            : ListView.builder(
                                itemCount: value.length,
                                itemBuilder: (context, index) {
                                  final item = value[index];
                                  final selected = item.itemTitle ==
                                      widget.controller.current?.itemTitle;
                                  return Padding(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 1),
                                    child: InkWell(
                                      borderRadius: AppRadius.rMd,
                                      hoverColor: AppColors.primarySoft
                                          .withOpacity(0.6),
                                      onTap: () {
                                        Navigator.of(context).pop(item);
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 8),
                                        decoration: BoxDecoration(
                                          color: selected
                                              ? AppColors.primarySoft
                                              : Colors.transparent,
                                          borderRadius: AppRadius.rMd,
                                        ),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    item.itemTitle,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      fontSize: 13,
                                                      fontWeight: selected
                                                          ? FontWeight.w600
                                                          : FontWeight.w400,
                                                      color: selected
                                                          ? AppColors.primary
                                                          : AppColors.textPrimary,
                                                    ),
                                                  ),
                                                  if (item.itemSubtitle
                                                      .isNotEmpty)
                                                    Padding(
                                                      padding:
                                                          const EdgeInsets.only(
                                                              top: 2),
                                                      child: Text(
                                                        item.itemSubtitle,
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: const TextStyle(
                                                          fontSize: 11,
                                                          color: AppColors
                                                              .textHint,
                                                        ),
                                                      ),
                                                    ),
                                                ],
                                              ),
                                            ),
                                            if (selected)
                                              const Icon(
                                                Icons.check_rounded,
                                                size: 18,
                                                color: AppColors.primary,
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                      );
                    },
                    selector: widget.controller.selectorList,
                  ),
                  Offstage(
                    offstage: !widget.isSelectApp,
                    child: _buildShowSelectSystemAppView(),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildShowSelectSystemAppView() {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          const Text(
            "显示系统应用",
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(width: 4),
          Selector<ListFilterController, bool>(
            selector: (context, controller) => controller._isShowSystemApp,
            builder: (context, isFilter, child) {
              return Checkbox(
                value: isFilter,
                onChanged: (value) async {
                  await widget.controller._setShowSystemApp(value ?? false);
                  widget.refreshCallback?.call();
                },
              );
            },
          )
        ],
      ),
    );
  }
}

class ListFilterItem {
  String itemTitle;

  ListFilterItem(this.itemTitle);

  /// 可选的列表副标题
  String get itemSubtitle => "";
}

class ListFilterController<T extends ListFilterItem> extends ChangeNotifier {
  final SelectorListPlusData<T> selectorList = SelectorListPlusData();

  final TextEditingController controller = TextEditingController();

  List<T> dataList = [];

  T? current;

  bool _isShowSystemApp = false;

  ListFilterController() {
    controller.addListener(() {
      if (controller.text.isEmpty) {
        selectorList.value = dataList;
        notifyListeners();
        return;
      }
      var list = dataList
          .where((element) => element.itemTitle.contains(controller.text))
          .toList();
      selectorList.value = list;
      notifyListeners();
    });
  }

  Future<T?> show(
    BuildContext context,
    List<T> data,
    T? current, {
    String? title,
    String? tipText,
    String? notFoundText,
    bool isSelectApp = false,
    Function()? refreshCallback,
  }) async {
    dataList = data;
    selectorList.value = data;
    this.current = current;
    if (isSelectApp) {
      _getIsShowSystemApp();
    }
    return await showDialog<T>(
      context: context,
      builder: (context) => ListFilterDialog(
        controller: this,
        title: title,
        tipText: tipText,
        notFoundText: notFoundText,
        isSelectApp: isSelectApp,
        refreshCallback: refreshCallback,
      ),
    );
  }

  void setData(List<T> data, {T? current}) {
    if (current != null) {
      this.current = current;
    }
    dataList = data;
    selectorList.value = dataList
        .where((element) => element.itemTitle.contains(controller.text))
        .toList();
    notifyListeners();
  }

  _setShowSystemApp(bool bool) async {
    _isShowSystemApp = bool;
    notifyListeners();
    var prefs = await SharedPreferences.getInstance();
    prefs.setBool(PackageHelpMixin.isShowSystemApp, bool);
  }

  void _getIsShowSystemApp() {
    SharedPreferences.getInstance().then((value) {
      _isShowSystemApp =
          value.getBool(PackageHelpMixin.isShowSystemApp) ?? false;
      notifyListeners();
    });
  }
}
