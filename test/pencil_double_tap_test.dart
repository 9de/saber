import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saber/data/file_manager/file_manager.dart';
import 'package:saber/data/flavor_config.dart';
import 'package:saber/data/pencil_interaction.dart';
import 'package:saber/data/prefs.dart';
import 'package:saber/data/tools/eraser.dart';
import 'package:saber/data/tools/highlighter.dart';
import 'package:saber/data/tools/pen.dart';
import 'package:saber/pages/editor/editor.dart';
import 'package:sbn/tool_id.dart';

import 'utils/test_mock_channel_handlers.dart';

void main() {
  group('Apple Pencil double tap', () {
    setUp(() {
      FlavorConfig.setup();
      FileManager.documentsDirectory =
          '$tmpDir/pencil_double_tap_test/'
          '${FileManager.appRootDirectoryPrefix}';
      stows.lastTool.value = ToolId.fountainPen;
    });

    testWidgets('switches pen to eraser and back, preserving settings', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(home: Editor(path: '/pencil-test')),
      );
      final state = tester.state<EditorState>(find.byType(Editor));
      addTearDown(state.cancelAutosaveAndMarkSaved);
      await tester._waitForEditorLoad(state);

      final pen = state.currentTool;
      expect(pen, isA<Pen>());
      (pen as Pen).color = Colors.red.withValues(alpha: 0.5);
      pen.options = pen.options.copyWith(size: 7, thinning: 0.25);

      PencilInteraction.handleDoubleTapForTesting();
      await tester.pump();
      expect(state.currentTool, isA<Eraser>());

      PencilInteraction.handleDoubleTapForTesting();
      await tester.pump();
      expect(state.currentTool, same(pen));
      expect(pen.color, Colors.red.withValues(alpha: 0.5));
      expect(pen.options.size, 7);
      expect(pen.options.thinning, 0.25);
    });

    testWidgets('switches highlighter to eraser and back', (tester) async {
      final highlighter = Highlighter();
      Highlighter.currentHighlighter = highlighter;
      stows.lastTool.value = ToolId.highlighter;

      await tester.pumpWidget(
        MaterialApp(home: Editor(path: '/pencil-highlighter-test')),
      );
      final state = tester.state<EditorState>(find.byType(Editor));
      addTearDown(state.cancelAutosaveAndMarkSaved);
      await tester._waitForEditorLoad(state);

      expect(state.currentTool, same(highlighter));
      highlighter.options = highlighter.options.copyWith(size: 30);

      PencilInteraction.handleDoubleTapForTesting();
      await tester.pump();
      expect(state.currentTool, isA<Eraser>());

      PencilInteraction.handleDoubleTapForTesting();
      await tester.pump();
      expect(state.currentTool, same(highlighter));
      expect(state.currentTool, isA<Highlighter>());
      expect(highlighter.options.size, 30);
      expect(highlighter.color, Highlighter().color);
    });
  });
}

extension on WidgetTester {
  Future<void> _waitForEditorLoad(EditorState state) async {
    for (var i = 0; i < 20 && state.coreInfo.readOnly; i++) {
      await pump(const Duration(milliseconds: 10));
    }
    expect(state.coreInfo.readOnly, isFalse);
  }
}
