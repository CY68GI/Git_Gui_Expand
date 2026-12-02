import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:git_gui_expand/core/localization/app_localizations.dart';
import 'package:git_gui_expand/core/theme/app_theme.dart';
import 'package:git_gui_expand/features/dialogs/system_font_picker_dialog.dart';
import 'package:git_gui_expand/l10n/app_l10n.dart';

void main() {
  testWidgets('system font picker loads, filters, clears, and shows no match', (
    WidgetTester tester,
  ) async {
    final semantics = tester.ensureSemantics();
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final fonts = Completer<List<String>>();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: _PickerHost(
            fontFamilies: fonts.future,
            selectedFamily: 'Segoe UI',
          ),
        ),
      ),
    );

    await tester.tap(find.text('打开字体选择器'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('正在加载已安装的系统字体...'), findsOneWidget);
    expect(_maxSemanticsLabelOccurrences(tester, '正在加载已安装的系统字体'), 1);

    fonts.complete(const ['Segoe UI', 'Microsoft YaHei UI', 'Noto Sans SC']);
    await tester.pumpAndSettle();
    expect(find.text('Segoe UI'), findsOneWidget);
    expect(find.text('Microsoft YaHei UI'), findsOneWidget);
    expect(find.text('Noto Sans SC'), findsNothing);

    await tester.enterText(find.byType(TextField), 'yahei');
    await tester.pump();
    expect(find.text('Microsoft YaHei UI'), findsOneWidget);
    expect(find.text('Segoe UI'), findsNothing);
    expect(find.textContaining('当前系统字体：Segoe UI'), findsOneWidget);

    await tester.tap(find.byTooltip('清除搜索'));
    await tester.pump();
    expect(find.text('Segoe UI'), findsOneWidget);
    expect(find.text('Microsoft YaHei UI'), findsOneWidget);
    expect(find.textContaining('当前系统字体：Segoe UI'), findsNothing);

    await tester.enterText(find.byType(TextField), 'missing family');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('没有匹配的系统字体'), findsOneWidget);
    expect(_maxSemanticsLabelOccurrences(tester, '没有匹配的系统字体'), 1);
    expect(_maxSemanticsLabelOccurrences(tester, '清除搜索以查看所有已安装字体'), 1);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('long font names support pointer and keyboard selection', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const longFamily =
        'A Very Long System Interface Font Family Name for Dense Desktop Tools';
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: _PickerHost(
            fontFamilies: Future.value(const [
              longFamily,
              'Microsoft YaHei UI',
            ]),
            selectedFamily: '',
          ),
        ),
      ),
    );

    await tester.tap(find.text('打开字体选择器'));
    await tester.pumpAndSettle();
    final longName = tester.widget<Text>(find.text(longFamily));
    expect(longName.maxLines, 2);
    expect(longName.overflow, TextOverflow.ellipsis);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text(longFamily));
    await tester.pumpAndSettle();
    expect(find.text('已选择 $longFamily'), findsOneWidget);

    await tester.tap(find.text('打开字体选择器'));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('已选择 Microsoft YaHei UI'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('picker identities remain stable across locale theme and font', (
    WidgetTester tester,
  ) async {
    final semantics = tester.ensureSemantics();
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const configurations = [
      (
        AppLocalizations.english,
        Brightness.light,
        'Inter UI',
        0.9,
        'System default',
      ),
      (
        AppLocalizations.simplifiedChinese,
        Brightness.dark,
        'Noto Sans SC',
        1.0,
        '系统默认（自动适配）',
      ),
      (
        AppLocalizations.traditionalChinese,
        Brightness.dark,
        'IBM Plex Sans',
        1.1,
        '系統預設（自動適配）',
      ),
    ];

    for (final configuration in configurations) {
      await tester.pumpWidget(
        _localizedApp(
          locale: configuration.$1,
          brightness: configuration.$2,
          fontFamily: configuration.$3,
          textScale: configuration.$4,
        ),
      );
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsIdentifier('dialog:system-font-picker.search'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsIdentifier('dialog:system-font-picker.automatic'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsIdentifier('dialog:system-font-picker.family:Segoe UI'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsIdentifier('dialog:system-font-picker.cancel'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsIdentifier('dialog:system-font-picker.close'),
        findsOneWidget,
      );

      final automatic = tester.getSemantics(
        find.bySemanticsIdentifier('dialog:system-font-picker.automatic'),
      );
      final family = tester.getSemantics(
        find.bySemanticsIdentifier('dialog:system-font-picker.family:Segoe UI'),
      );
      expect(
        automatic.getSemanticsData().flagsCollection.isSelected,
        ui.Tristate.isTrue,
      );
      expect(_maxSemanticsLabelOccurrences(tester, configuration.$5), 1);
      expect(
        family.getSemanticsData().flagsCollection.isSelected,
        ui.Tristate.isFalse,
      );

      await tester.enterText(find.byType(TextField), 'sego');
      await tester.pump();
      expect(
        find.bySemanticsIdentifier('dialog:system-font-picker.clear-search'),
        findsOneWidget,
      );

      await tester.tap(
        find.bySemanticsIdentifier('dialog:system-font-picker.close'),
      );
      await tester.pumpAndSettle();
    }

    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('picker supports ordered keyboard traversal and cancellation', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: _PickerHost(
            fontFamilies: Future.value(const [
              'Segoe UI',
              'Microsoft YaHei UI',
            ]),
            selectedFamily: 'Segoe UI',
          ),
        ),
      ),
    );

    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'sego');
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('已选择系统默认'), findsOneWidget);

    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('已选择 Microsoft YaHei UI'), findsOneWidget);

    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('选择系统字体'), findsNothing);
    expect(find.text('已选择 Microsoft YaHei UI'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

int _maxSemanticsLabelOccurrences(WidgetTester tester, String fragment) {
  // ignore: deprecated_member_use
  final root = tester.binding.pipelineOwner.semanticsOwner?.rootSemanticsNode;
  if (root == null) return 0;
  final pattern = RegExp(RegExp.escape(fragment));
  var maximum = 0;
  void visit(SemanticsNode node) {
    final occurrences = pattern
        .allMatches(node.getSemanticsData().label)
        .length;
    if (occurrences > maximum) maximum = occurrences;
    node.visitChildren((child) {
      visit(child);
      return true;
    });
  }

  visit(root);
  return maximum;
}

Widget _localizedApp({
  required Locale locale,
  required Brightness brightness,
  required String fontFamily,
  required double textScale,
}) {
  final theme = brightness == Brightness.light
      ? AppTheme.light(fontFamily: fontFamily)
      : AppTheme.dark(fontFamily: fontFamily);
  return MaterialApp(
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const [
      AppL10n.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    theme: theme,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(textScale)),
      child: child ?? const SizedBox.shrink(),
    ),
    home: Scaffold(
      body: _PickerHost(
        fontFamilies: Future.value(const ['Segoe UI', 'Microsoft YaHei UI']),
        selectedFamily: '',
      ),
    ),
  );
}

class _PickerHost extends StatefulWidget {
  const _PickerHost({required this.fontFamilies, required this.selectedFamily});

  final Future<List<String>> fontFamilies;
  final String selectedFamily;

  @override
  State<_PickerHost> createState() => _PickerHostState();
}

class _PickerHostState extends State<_PickerHost> {
  FontFamilySelection? _selection;

  Future<void> _openPicker() async {
    final selection = await showSystemFontPicker(
      context: context,
      fontFamilies: widget.fontFamilies,
      selectedFamily: widget.selectedFamily,
    );
    if (!mounted || selection == null) return;
    setState(() => _selection = selection);
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FilledButton(onPressed: _openPicker, child: const Text('打开字体选择器')),
          if (_selection != null)
            Text(
              _selection!.isSystemDefault
                  ? '已选择系统默认'
                  : '已选择 ${_selection!.family}',
            ),
        ],
      ),
    );
  }
}
