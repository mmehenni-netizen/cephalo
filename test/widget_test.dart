import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/widgets/app_sidebar.dart';
import 'package:odf_ai/main.dart';

void main() {
  testWidgets('Cephalo app starts', (WidgetTester tester) async {
    await tester.pumpWidget(const OdfAiApp());

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.title, 'Cephalo');
  });

  testWidgets('Hover and tap update the selected sidebar item', (
    WidgetTester tester,
  ) async {
    var selected = SidebarDestination.aiAnalysis;
    await tester.pumpWidget(
      _SidebarHost(
        initialSelection: selected,
        onSelection: (destination) => selected = destination,
      ),
    );

    final reports = find.text('Reports');
    final reportsBackground = find.ancestor(
      of: reports,
      matching: find.byType(AnimatedContainer),
    );
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: tester.getCenter(reports));
    await mouse.moveTo(tester.getCenter(reports));
    await tester.pump(const Duration(milliseconds: 150));
    expect(
      (tester.widget<AnimatedContainer>(reportsBackground).decoration!
              as BoxDecoration)
          .color,
      AppColors.sidebarHover,
    );

    await tester.tap(reports);
    await tester.pump(const Duration(milliseconds: 150));
    expect(selected, SidebarDestination.reports);
    expect(
      (tester.widget<AnimatedContainer>(reportsBackground).decoration!
              as BoxDecoration)
          .color,
      AppColors.sidebarActive,
    );
  });

  testWidgets('Sidebar items can be selected with the keyboard', (
    WidgetTester tester,
  ) async {
    var selected = SidebarDestination.reports;
    await tester.pumpWidget(
      _SidebarHost(
        initialSelection: selected,
        onSelection: (destination) => selected = destination,
      ),
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    final aiAnalysisContainer = find
        .ancestor(
          of: find.text('AI Analysis'),
          matching: find.byType(AnimatedContainer),
        )
        .first;
    final decoration =
        tester.widget<AnimatedContainer>(aiAnalysisContainer).decoration
            as BoxDecoration;
    expect(decoration.border, isA<Border>());

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();

    expect(selected, SidebarDestination.aiAnalysis);

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();

    expect(selected, SidebarDestination.reports);
  });
}

class _SidebarHost extends StatefulWidget {
  const _SidebarHost({
    required this.initialSelection,
    required this.onSelection,
  });

  final SidebarDestination initialSelection;
  final ValueChanged<SidebarDestination> onSelection;

  @override
  State<_SidebarHost> createState() => _SidebarHostState();
}

class _SidebarHostState extends State<_SidebarHost> {
  late SidebarDestination _selected = widget.initialSelection;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Row(
          children: [
            AppSidebar(
              selected: _selected,
              onSelected: (destination) {
                setState(() => _selected = destination);
                widget.onSelection(destination);
              },
            ),
            const Expanded(child: SizedBox.shrink()),
          ],
        ),
      ),
    );
  }
}
