import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saber/components/home/shared_import_dialog.dart';
import 'package:saber/data/file_manager/file_manager.dart';
import 'package:saber/data/flavor_config.dart';

import 'utils/test_mock_channel_handlers.dart';

void main() {
  testWidgets('shared import dialog expands folders and returns destination', (
    tester,
  ) async {
    FlavorConfig.setup();
    final rootDir =
        '$tmpDir/shared_import_dialog_test/'
        '${FileManager.appRootDirectoryPrefix}';
    if (Directory(rootDir).existsSync()) {
      Directory(rootDir).deleteSync(recursive: true);
    }
    FileManager.documentsDirectory = rootDir;
    Directory('$rootDir/Maths/Week 1').createSync(recursive: true);
    Directory('$rootDir/Physics').createSync(recursive: true);

    String? selectedFolder;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                selectedFolder = await showDialog<String>(
                  context: context,
                  builder: (context) => const SharedImportDialog(
                    fileNames: ['notes.pdf'],
                  ),
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pump();

    // Folder listing uses real async file I/O, so let it finish in real time
    // while the dialog's loading indicator is visible.
    for (var i = 0; i < 40 && find.text('Root').evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 25)),
      );
      await tester.pump();
    }

    expect(find.byKey(const ValueKey('shared-folder-row-/')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('shared-folder-row-/Maths/')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('shared-folder-row-/Maths/Week 1/')),
      findsNothing,
    );

    await tester.tap(find.byKey(const ValueKey('shared-folder-toggle-/Maths/')));
    await tester.pump();
    expect(
      find.byKey(const ValueKey('shared-folder-row-/Maths/Week 1/')),
      findsOneWidget,
    );

    await tester.tap(
      find.byKey(const ValueKey('shared-folder-row-/Maths/Week 1/')),
    );
    await tester.pump();
    expect(find.text('Destination: /Maths/Week 1/'), findsOneWidget);

    await tester.tap(find.text('Import'));
    await tester.pumpAndSettle();
    expect(selectedFolder, '/Maths/Week 1/');
  });
}
