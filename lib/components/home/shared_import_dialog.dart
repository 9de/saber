import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saber/components/theming/adaptive_alert_dialog.dart';
import 'package:saber/components/theming/adaptive_circular_progress_indicator.dart';
import 'package:saber/data/file_manager/file_manager.dart';
import 'package:saber/i18n/strings.g.dart';

/// A folder in the destination picker tree.
class ImportFolder {
  const new({required this.name, required this.path, required this.children});

  final String name;

  /// Absolute folder path ending with a slash, e.g. `/` or `/Maths/`.
  final String path;
  final List<ImportFolder> children;
}

/// Lets the user pick a destination folder for shared files.
///
/// Pops with the selected folder path (ending with a slash), or `null` when
/// cancelled.
class SharedImportDialog extends StatefulWidget {
  const new({super.key, required this.fileNames});

  final List<String> fileNames;

  @override
  State<SharedImportDialog> createState() => _SharedImportDialogState();
}

class _SharedImportDialogState extends State<SharedImportDialog> {
  ImportFolder? _root;
  var _loading = true;
  var _selectedPath = '/';
  final _expandedPaths = <String>{'/'};

  @override
  void initState() {
    super.initState();
    _loadFolders();
  }

  Future<void> _loadFolders() async {
    final root = ImportFolder(
      name: 'Root',
      path: '/',
      children: await _loadChildren('/'),
    );
    if (!mounted) return;
    setState(() {
      _root = root;
      _loading = false;
    });
  }

  Future<List<ImportFolder>> _loadChildren(String parentPath) async {
    final directoryChildren = await FileManager.getChildrenOfDirectory(
      parentPath,
    );
    if (directoryChildren == null) return const [];

    final folders = <ImportFolder>[];
    for (final name in directoryChildren.directories) {
      final path = '$parentPath$name/';
      folders.add(
        ImportFolder(
          name: name,
          path: path,
          children: await _loadChildren(path),
        ),
      );
    }
    return folders;
  }

  String get _selectedDisplayName =>
      _selectedPath == '/' ? 'Root' : _selectedPath;

  void _toggleFolder(String path) {
    setState(() {
      if (!_expandedPaths.remove(path)) {
        _expandedPaths.add(path);
      }
    });
  }

  List<Widget> _buildRows(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    final rows = <Widget>[];

    void addFolder(ImportFolder folder, int depth) {
      final isSelected = _selectedPath == folder.path;
      final isExpanded = _expandedPaths.contains(folder.path);
      final hasChildren = folder.children.isNotEmpty;

      rows.add(
        GestureDetector(
          key: ValueKey('shared-folder-row-${folder.path}'),
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => _selectedPath = folder.path),
          child: Container(
            color: isSelected
                ? colorScheme.primaryContainer
                : Colors.transparent,
            padding: const .symmetric(vertical: 2),
            child: Row(
              children: [
                SizedBox(width: 4 + depth * 18),
                SizedBox.square(
                  dimension: 32,
                  child: hasChildren
                      ? IconButton(
                          key: ValueKey('shared-folder-toggle-${folder.path}'),
                          padding: .zero,
                          constraints: const BoxConstraints.tightFor(
                            width: 32,
                            height: 32,
                          ),
                          tooltip: isExpanded ? 'Collapse' : 'Expand',
                          icon: Icon(
                            isExpanded
                                ? Icons.expand_more
                                : Icons.chevron_right,
                            size: 20,
                          ),
                          onPressed: () => _toggleFolder(folder.path),
                        )
                      : null,
                ),
                Icon(
                  isSelected ? Icons.folder_open : Icons.folder,
                  size: 20,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    folder.name,
                    overflow: .ellipsis,
                    style: const TextStyle(fontSize: 14),
                  ),
                ),
                if (isSelected)
                  Icon(
                    Icons.check_circle,
                    size: 18,
                    color: colorScheme.primary,
                  ),
                const SizedBox(width: 6),
              ],
            ),
          ),
        ),
      );

      if (isExpanded) {
        for (final child in folder.children) {
          addFolder(child, depth + 1);
        }
      }
    }

    final root = _root;
    if (root != null) addFolder(root, 0);
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.fileNames.length;
    final fileSummary = count == 1
        ? '"${widget.fileNames.first}"'
        : '$count shared files';

    return AdaptiveAlertDialog(
      title: Text(t.home.create.importNote),
      content: SizedBox(
        width: 300,
        height: 360,
        child: Column(
          crossAxisAlignment: .start,
          children: [
            Text('Choose a folder for $fileSummary:'),
            const SizedBox(height: 6),
            Text(
              'Destination: $_selectedDisplayName',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _loading
                  ? const Center(child: AdaptiveCircularProgressIndicator())
                  : DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: ColorScheme.of(context).outlineVariant
                              .withValues(alpha: 0.6),
                        ),
                        borderRadius: const .all(.circular(8)),
                      ),
                      child: ListView(
                        padding: const .symmetric(vertical: 4),
                        children: _buildRows(context),
                      ),
                    ),
            ),
          ],
        ),
      ),
      actions: [
        CupertinoDialogAction(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.common.cancel),
        ),
        CupertinoDialogAction(
          onPressed: () {
            if (_loading) return;
            Navigator.of(context).pop(_selectedPath);
          },
          child: Text(t.editor.menu.import),
        ),
      ],
    );
  }
}
