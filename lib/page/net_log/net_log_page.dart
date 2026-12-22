import 'package:android_tool/page/common/base_page.dart';
import 'package:android_tool/page/net_log/net_log_parser.dart';
import 'package:android_tool/page/net_log/net_log_view_model.dart';
import 'package:android_tool/theme/app_theme.dart';
import 'package:android_tool/widget/json_syntax_text.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// 网络日志：解析并展示 App 通过 logcat 打印的结构化网络请求。
class NetLogPage extends StatefulWidget {
  final String deviceId;

  const NetLogPage({Key? key, required this.deviceId}) : super(key: key);

  @override
  State<NetLogPage> createState() => _NetLogPageState();
}

class _NetLogPageState extends BasePage<NetLogPage, NetLogViewModel> {
  final TextEditingController _jsonSearchController = TextEditingController();
  final Map<String, GlobalKey> _jsonLineKeys = {};

  String _jsonQuery = '';
  int _jsonMatchIndex = 0;

  @override
  void initState() {
    super.initState();
    viewModel.init();
  }

  @override
  void dispose() {
    _jsonSearchController.dispose();
    super.dispose();
  }

  @override
  Widget contentView(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 14),
        _toolbarView(context),
        const SizedBox(height: 10),
        _filterBarView(),
        const SizedBox(height: 10),
        Expanded(child: _bodyView()),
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

  Widget _toolbarView(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          _label("TAG"),
          SizedBox(
            width: 170,
            height: 34,
            child: TextField(
              controller: viewModel.tagController,
              decoration: const InputDecoration(
                hintText: "默认 CommonApiHelper",
              ),
              style: const TextStyle(fontSize: 13),
              onSubmitted: (_) {
                viewModel.applyTag();
              },
            ),
          ),
          const SizedBox(width: 6),
          OutlinedButton(
            onPressed: () {
              viewModel.applyTag();
            },
            child: const Text("应用"),
          ),
          const SizedBox(width: 10),
          Selector<NetLogViewModel, bool>(
            selector: (context, viewModel) => viewModel.isCapturing,
            builder: (context, isCapturing, child) {
              if (isCapturing) {
                return OutlinedButton.icon(
                  onPressed: () {
                    viewModel.stopCapture();
                  },
                  icon: const Icon(Icons.stop_rounded, size: 16),
                  label: const Text("停止抓取"),
                );
              }
              return FilledButton.icon(
                onPressed: () {
                  viewModel.startCapture();
                },
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 34),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                icon: const Icon(Icons.play_arrow_rounded, size: 17),
                label: const Text("开始抓取"),
              );
            },
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: () {
              viewModel.clearRecords();
            },
            icon: const Icon(Icons.delete_sweep_outlined, size: 16),
            label: const Text("清空"),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: () {
              viewModel.exportRecords();
            },
            icon: const Icon(Icons.file_download_outlined, size: 16),
            label: const Text("导出 JSON"),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Consumer<NetLogViewModel>(
                    builder: (context, viewModel, child) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Text(
                          "已捕获 ${viewModel.records.length} · 成功 ${viewModel.okCount} · 失败 ${viewModel.errorCount}",
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 10),
                  Selector<NetLogViewModel, bool>(
                    selector: (context, viewModel) => viewModel.isCapturing,
                    builder: (context, isCapturing, child) {
                      return Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isCapturing
                                  ? AppColors.success
                                  : AppColors.textHint,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            isCapturing ? "抓取中" : "已停止",
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterBarView() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          _label("搜索"),
          Expanded(
            child: SizedBox(
              height: 34,
              child: TextField(
                controller: viewModel.searchController,
                decoration: const InputDecoration(
                  hintText: "搜索 URL 或接口路径",
                  prefixIcon: Icon(Icons.search_rounded,
                      size: 17, color: AppColors.textHint),
                  prefixIconConstraints:
                      BoxConstraints(minWidth: 32, minHeight: 32),
                ),
                style: const TextStyle(fontSize: 13),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Selector<NetLogViewModel, bool>(
            selector: (context, viewModel) => viewModel.onlyFailed,
            builder: (context, onlyFailed, child) {
              return Checkbox(
                value: onlyFailed,
                onChanged: (value) {
                  viewModel.setOnlyFailed(value ?? false);
                },
              );
            },
          ),
          _label("只看失败"),
        ],
      ),
    );
  }

  Widget _bodyView() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Expanded(flex: 2, child: _recordListView()),
          const SizedBox(width: 12),
          Expanded(flex: 3, child: _recordDetailView()),
        ],
      ),
    );
  }

  Widget _recordListView() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: AppRadius.rLg,
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Consumer<NetLogViewModel>(
        builder: (context, viewModel, child) {
          final list = viewModel.filteredRecords;
          if (list.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.wifi_tethering_rounded,
                      size: 40, color: AppColors.textHint),
                  const SizedBox(height: 10),
                  Text(
                    viewModel.records.isEmpty ? "暂无请求日志" : "没有匹配的请求",
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textHint,
                    ),
                  ),
                ],
              ),
            );
          }
          return ListView.separated(
            itemCount: list.length,
            separatorBuilder: (context, index) =>
                const Divider(height: 1, color: AppColors.border),
            itemBuilder: (context, index) {
              final record = list[index];
              final isSelected = viewModel.selected?.id == record.id;
              return MouseRegion(
                cursor: SystemMouseCursors.click,
                child: InkWell(
                  onTap: () {
                    _selectRecord(record);
                  },
                  hoverColor: AppColors.primarySoft.withOpacity(0.5),
                  child: Container(
                    color: isSelected
                        ? AppColors.primarySoft
                        : Colors.transparent,
                    padding:
                        const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                    child: Row(
                      children: [
                        _methodBadge(record.method),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                record.path,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: isSelected
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                  color: isSelected
                                      ? AppColors.primary
                                      : AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Row(
                                children: [
                                  Text(
                                    record.time,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textHint,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    _statusLabel(record),
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: _statusColor(record),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _recordDetailView() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: AppRadius.rLg,
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Consumer<NetLogViewModel>(
        builder: (context, viewModel, child) {
          final record = viewModel.selected;
          if (record == null) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.description_outlined,
                      size: 40, color: AppColors.textHint),
                  SizedBox(height: 10),
                  Text(
                    "选择一条请求查看详情",
                    style: TextStyle(fontSize: 13, color: AppColors.textHint),
                  ),
                ],
              ),
            );
          }
          final matches = _computeJsonMatches(record);
          final currentIndex = matches.isEmpty
              ? -1
              : _jsonMatchIndex.clamp(0, matches.length - 1);
          final currentMatch = currentIndex >= 0 ? matches[currentIndex] : null;
          return Column(
            children: [
              _jsonSearchBarView(matches.length, currentIndex),
              const Divider(height: 1, color: AppColors.border),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _methodBadge(record.method),
                          const SizedBox(width: 8),
                          Expanded(
                            child: SelectableText(
                              record.url,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          TextButton(
                            onPressed: () {
                              viewModel.copyAll(record);
                            },
                            style: TextButton.styleFrom(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text("复制全部",
                                style: TextStyle(fontSize: 12)),
                          ),
                          IconButton(
                            iconSize: 17,
                            tooltip: "复制接口地址",
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            icon: const Icon(Icons.copy_rounded,
                                color: AppColors.textSecondary),
                            onPressed: () {
                              viewModel.copyText(record.url);
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _infoChip("时间", record.time),
                          _infoChip("状态", _statusLabel(record),
                              color: _statusColor(record)),
                          if (record.code != null)
                            _infoChip("code", record.code.toString()),
                          _infoChip("大小", "${record.size} 字符"),
                          if (record.repaired) _tagChip("已修复 JSON"),
                          if (record.respTruncated) _tagChip("已截断"),
                        ],
                      ),
                      if (record.message.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(
                          "msg：${record.message}",
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      _sectionView("业务参数", record.biz, currentMatch),
                      _sectionView("请求参数", record.req, currentMatch),
                      _sectionView("响应数据", record.resp, currentMatch),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _jsonSearchBarView(int matchCount, int currentIndex) {
    final hasQuery = _jsonQuery.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
      child: Row(
        children: [
          Expanded(
            child: SizedBox(
              height: 32,
              child: TextField(
                controller: _jsonSearchController,
                style: const TextStyle(fontSize: 12),
                decoration: InputDecoration(
                  hintText: "搜索 JSON 内容",
                  prefixIcon: const Icon(Icons.search_rounded,
                      size: 16, color: AppColors.textHint),
                  prefixIconConstraints:
                      const BoxConstraints(minWidth: 30, minHeight: 30),
                  suffixIcon: hasQuery
                      ? InkWell(
                          onTap: _clearJsonSearch,
                          borderRadius: BorderRadius.circular(8),
                          child: const Padding(
                            padding: EdgeInsets.all(6),
                            child: Icon(Icons.close_rounded,
                                size: 14, color: AppColors.textHint),
                          ),
                        )
                      : null,
                  suffixIconConstraints:
                      const BoxConstraints(minWidth: 24, minHeight: 24),
                ),
                onChanged: _onJsonSearchChanged,
                onSubmitted: (_) {
                  _jumpJsonMatch(1);
                },
              ),
            ),
          ),
          if (hasQuery) ...[
            const SizedBox(width: 10),
            Text(
              matchCount == 0 ? "无匹配" : "${currentIndex + 1}/$matchCount",
              style: TextStyle(
                fontSize: 12,
                color:
                    matchCount == 0 ? AppColors.danger : AppColors.textSecondary,
              ),
            ),
            const SizedBox(width: 2),
            _jsonNavButton(Icons.keyboard_arrow_up_rounded, "上一个",
                matchCount == 0 ? null : () => _jumpJsonMatch(-1)),
            _jsonNavButton(Icons.keyboard_arrow_down_rounded, "下一个",
                matchCount == 0 ? null : () => _jumpJsonMatch(1)),
          ],
        ],
      ),
    );
  }

  Widget _jsonNavButton(IconData icon, String tooltip, VoidCallback? onTap) {
    return IconButton(
      onPressed: onTap,
      tooltip: tooltip,
      icon: Icon(icon, size: 18),
      color: AppColors.textSecondary,
      disabledColor: AppColors.textHint,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
      visualDensity: VisualDensity.compact,
    );
  }

  void _onJsonSearchChanged(String value) {
    setState(() {
      _jsonQuery = value.trim();
      _jsonMatchIndex = 0;
    });
    _scrollToCurrentJsonMatchAfterFrame();
  }

  void _clearJsonSearch() {
    _jsonSearchController.clear();
    setState(() {
      _jsonQuery = '';
      _jsonMatchIndex = 0;
    });
  }

  void _jumpJsonMatch(int delta) {
    final record = viewModel.selected;
    if (record == null) {
      return;
    }
    final count = _computeJsonMatches(record).length;
    if (count == 0) {
      return;
    }
    setState(() {
      final current = _jsonMatchIndex.clamp(0, count - 1);
      _jsonMatchIndex = (current + delta + count) % count;
    });
    _scrollToCurrentJsonMatchAfterFrame();
  }

  void _selectRecord(NetLogRecord record) {
    viewModel.selectRecord(record);
    setState(() {
      _jsonMatchIndex = 0;
    });
    if (_jsonQuery.isNotEmpty) {
      _scrollToCurrentJsonMatchAfterFrame();
    }
  }

  void _scrollToCurrentJsonMatchAfterFrame() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _scrollToCurrentJsonMatch();
    });
  }

  void _scrollToCurrentJsonMatch() {
    final record = viewModel.selected;
    if (record == null || _jsonQuery.isEmpty) {
      return;
    }
    final matches = _computeJsonMatches(record);
    if (matches.isEmpty) {
      return;
    }
    final match = matches[_jsonMatchIndex.clamp(0, matches.length - 1)];
    final context = _jsonLineKey(match.section, match.line).currentContext;
    if (context == null) {
      return;
    }
    Scrollable.ensureVisible(
      context,
      alignment: 0.3,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
    );
  }

  GlobalKey _jsonLineKey(String section, int line) {
    return _jsonLineKeys.putIfAbsent("$section:$line", () => GlobalKey());
  }

  String _jsonDisplayText(String content) {
    final pretty = prettyJson(content);
    return pretty.isEmpty ? "（空）" : pretty;
  }

  /// 计算当前记录 + 搜索词在三段 JSON 中的全部匹配项
  List<_JsonMatch> _computeJsonMatches(NetLogRecord record) {
    final query = _jsonQuery.toLowerCase();
    if (query.isEmpty) {
      return const [];
    }
    final sections = <String, String>{
      "业务参数": _jsonDisplayText(record.biz),
      "请求参数": _jsonDisplayText(record.req),
      "响应数据": _jsonDisplayText(record.resp),
    };
    final result = <_JsonMatch>[];
    sections.forEach((section, text) {
      final lines = text.split('\n');
      for (var lineIndex = 0; lineIndex < lines.length; lineIndex++) {
        final lower = lines[lineIndex].toLowerCase();
        var from = 0;
        while (true) {
          final idx = lower.indexOf(query, from);
          if (idx == -1) {
            break;
          }
          result.add(_JsonMatch(
            section: section,
            line: lineIndex,
            start: idx,
          ));
          from = idx + query.length;
        }
      }
    });
    return result;
  }

  Widget _sectionView(String title, String content, _JsonMatch? currentMatch) {
    final pretty = prettyJson(content);
    final display = pretty.isEmpty ? "（空）" : pretty;
    final lines = display.split('\n');
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              const Spacer(),
              if (content.isNotEmpty)
                InkWell(
                  borderRadius: BorderRadius.circular(6),
                  onTap: () {
                    viewModel.copyText(pretty.isEmpty ? content : pretty);
                  },
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 2, horizontal: 6),
                    child: Text(
                      "复制",
                      style: TextStyle(fontSize: 12, color: AppColors.primary),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: AppRadius.rMd,
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < lines.length; i++)
                  _jsonLineView(title, i, lines[i], currentMatch),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _jsonLineView(
      String section, int lineIndex, String line, _JsonMatch? currentMatch) {
    final lineText = line.isEmpty ? " " : line;
    final isCurrentLine = currentMatch != null &&
        currentMatch.section == section &&
        currentMatch.line == lineIndex;
    final widget = JsonSyntaxText(
      lineText,
      fontSize: 12,
      highlight: _jsonQuery,
      currentMatchStart: isCurrentLine ? currentMatch.start : -1,
    );
    if (_jsonQuery.isEmpty) {
      return widget;
    }
    return KeyedSubtree(
      key: _jsonLineKey(section, lineIndex),
      child: widget,
    );
  }

  String _statusLabel(NetLogRecord record) {
    if (record.status == 'ok') {
      return "成功";
    }
    if (record.status == 'error') {
      return "失败";
    }
    return "未解析";
  }

  Color _statusColor(NetLogRecord record) {
    if (record.status == 'ok') {
      return AppColors.success;
    }
    if (record.status == 'error') {
      return AppColors.danger;
    }
    return AppColors.textHint;
  }

  Widget _methodBadge(String method) {
    Color color;
    switch (method) {
      case "GET":
        color = AppColors.success;
        break;
      case "POST":
        color = AppColors.blue;
        break;
      case "PUT":
      case "PATCH":
        color = AppColors.orange;
        break;
      case "DELETE":
        color = AppColors.danger;
        break;
      default:
        color = AppColors.slate;
    }
    return Container(
      width: 46,
      height: 20,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        method,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  Widget _infoChip(String label, String value, {Color? color}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        "$label：$value",
        style: TextStyle(
          fontSize: 11,
          color: color ?? AppColors.textSecondary,
        ),
      ),
    );
  }

  Widget _tagChip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.orange.withOpacity(0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11,
          color: AppColors.warning,
        ),
      ),
    );
  }

  @override
  createViewModel() {
    return NetLogViewModel(
      context,
      widget.deviceId,
    );
  }
}

/// 详情 JSON 中的一处搜索匹配
class _JsonMatch {
  final String section;
  final int line;
  final int start;

  const _JsonMatch({
    required this.section,
    required this.line,
    required this.start,
  });
}
