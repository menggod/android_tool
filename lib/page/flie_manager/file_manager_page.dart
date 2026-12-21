import 'package:android_tool/page/common/base_page.dart';
import 'package:android_tool/page/flie_manager/file_model.dart';
import 'package:android_tool/theme/app_theme.dart';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:selector_plus/selector_plus.dart';

import 'file_manager_view_model.dart';

class FileManagerPage extends StatefulWidget {
  final String deviceId;

  const FileManagerPage(this.deviceId, {Key? key}) : super(key: key);

  @override
  _FileManagerPageState createState() => _FileManagerPageState();
}

class _FileManagerPageState
    extends BasePage<FileManagerPage, FileManagerViewModel> {
  @override
  initState() {
    super.initState();
    viewModel.init();
  }

  @override
  Widget contentView(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
          child: Row(
            children: [
              Selector<FileManagerViewModel, bool>(
                selector: (context, viewModel) =>
                    viewModel.currentPath != viewModel.rootPath,
                builder: (context, canBack, child) {
                  return _headerButton(
                    Icons.arrow_back_rounded,
                    "返回上一级",
                    canBack ? viewModel.backFolder : null,
                  );
                },
              ),
              const SizedBox(width: 8),
              Expanded(child: _breadcrumbView()),
              const SizedBox(width: 8),
              _headerButton(Icons.refresh_rounded, "刷新", viewModel.refresh),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(24, 4, 20, 8),
          child: Row(
            children: [
              Icon(Icons.drive_file_move_outline,
                  size: 14, color: AppColors.textHint),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  "将电脑文件拖到此区域可传输到设备，右键文件可删除或保存",
                  style: TextStyle(fontSize: 11, color: AppColors.textHint),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: DropTarget(
            onDragDone: (data) {
              viewModel.onDragDone(data, -1);
            },
            child: SelectorListPlus<FileManagerViewModel, FileModel>(
              selector: viewModel.files,
              builder: (context, value, child) {
                if (value.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.folder_open_rounded,
                            size: 56, color: AppColors.textHint),
                        SizedBox(height: 12),
                        Text(
                          "暂无文件",
                          style: TextStyle(
                            fontSize: 14,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          "拖拽电脑文件到此处即可上传",
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textHint,
                          ),
                        ),
                      ],
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  itemCount: value.length,
                  itemBuilder: (context, index) {
                    return itemView(value[index], index);
                  },
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _headerButton(IconData icon, String tooltip, VoidCallback? onPressed) {
    return Tooltip(
      message: tooltip,
      child: IconButton(
        icon: Icon(icon, size: 19),
        onPressed: onPressed,
        style: IconButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: AppColors.textSecondary,
          disabledForegroundColor: AppColors.textHint,
          fixedSize: const Size(36, 36),
          minimumSize: const Size(36, 36),
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.rMd,
            side: const BorderSide(color: AppColors.border),
          ),
        ),
      ),
    );
  }

  Widget _breadcrumbView() {
    return Selector<FileManagerViewModel, String>(
      selector: (context, viewModel) => viewModel.currentPath,
      builder: (context, path, child) {
        final segments =
            path.split('/').where((element) => element.isNotEmpty).toList();
        final children = <Widget>[];
        var accumulated = '/';
        for (var i = 0; i < segments.length; i++) {
          accumulated += '${segments[i]}/';
          final target = accumulated;
          final isLast = i == segments.length - 1;
          if (i > 0) {
            children.add(const Padding(
              padding: EdgeInsets.symmetric(horizontal: 2),
              child: Icon(Icons.chevron_right_rounded,
                  size: 16, color: AppColors.textHint),
            ));
          }
          children.add(MouseRegion(
            cursor:
                isLast ? SystemMouseCursors.basic : SystemMouseCursors.click,
            child: InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: isLast
                  ? null
                  : () {
                      viewModel.jumpToPath(target);
                    },
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Text(
                  segments[i],
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isLast ? FontWeight.w600 : FontWeight.w400,
                    color: isLast ? AppColors.textPrimary : AppColors.primary,
                  ),
                ),
              ),
            ),
          ));
        }
        return Tooltip(
          message: path,
          waitDuration: const Duration(milliseconds: 200),
          showDuration: const Duration(seconds: 6),
          textStyle: const TextStyle(fontSize: 12, color: Colors.white),
          child: Container(
            height: 36,
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: AppRadius.rMd,
              border: Border.all(color: AppColors.border),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  const Icon(Icons.folder_outlined,
                      size: 16, color: AppColors.primary),
                  const SizedBox(width: 4),
                  ...children,
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget itemView(FileModel model, int index) {
    return Selector<FileManagerViewModel, bool>(
      selector: (context, value) => model.isSelect,
      builder: (context, isSelect, child) {
        return DropTarget(
          enable: model.type != FileManagerViewModel.typeBackFolder,
          onDragEntered: (data) {
            viewModel.onDragEntered(data, index);
          },
          onDragDone: (data) {
            viewModel.onDragDone(data, index);
          },
          onDragExited: (data) {
            viewModel.onDragExited(data, index);
          },
          child: _FileRowContent(
            selected: isSelect,
            onTap: () {
              viewModel.openFolder(model);
            },
            onPointerDown: (event) {
              viewModel.onPointerDown(context, event, index);
            },
            child: Row(
              children: [
                _fileIcon(model),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    model.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                if (model.type == FileManagerViewModel.typeFolder)
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: AppColors.textHint,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _fileIcon(FileModel model) {
    Color color;
    if (model.type == FileManagerViewModel.typeFolder) {
      color = AppColors.blue;
    } else if (model.type == FileManagerViewModel.typeLinkFile) {
      color = AppColors.purple;
    } else {
      color = AppColors.slate;
    }
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(
        model.icon ?? Icons.insert_drive_file,
        size: 18,
        color: color,
      ),
    );
  }

  @override
  createViewModel() {
    return FileManagerViewModel(
      context,
      widget.deviceId,
    );
  }
}

/// 文件行：不做 hover 背景变化，避免鼠标快速划过时逐行重绘造成视觉卡顿
class _FileRowContent extends StatelessWidget {
  final bool selected;
  final VoidCallback onTap;
  final void Function(PointerDownEvent) onPointerDown;
  final Widget child;

  const _FileRowContent({
    Key? key,
    required this.selected,
    required this.onTap,
    required this.onPointerDown,
    required this.child,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: Listener(
        onPointerDown: onPointerDown,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 2),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: selected ? AppColors.primarySoft : Colors.white,
              borderRadius: AppRadius.rMd,
              border: Border.all(
                color: selected
                    ? AppColors.primary.withOpacity(0.4)
                    : AppColors.border,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
