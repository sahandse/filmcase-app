import 'dart:io';

/// Prints per-area architecture metrics for the Flutter app.
///
/// Run from the repository root: `dart run flutter/tool/arch_check.dart`
/// or from `flutter/`: `dart run tool/arch_check.dart`.
///
/// Columns:
/// - files/lines: size of the area
/// - setState: `setState(` calls
/// - stateful: `StatefulWidget` subclasses
/// - relImp: relative imports outside the generated DI config
/// - ctrl: Bloc/Cubit classes
/// - unAnnot: manual `sl.register*` calls outside generated DI
/// - fsNum: raw `fontSize: <number>` sites
/// - presData: presentation files importing data/dio/api client
/// - domImpure: domain files importing Flutter/Dio
/// - svcCall: presentation files calling the service locator (`sl<`)
/// - mpvApi: media_kit `NativePlayer` references outside the player seam
void main(List<String> args) {
  final strict = args.contains('--strict');
  final lib = _findLib();
  final areas = <String, List<File>>{'core': []};
  for (final entity in Directory('${lib.path}/features').listSync()) {
    if (entity is Directory) areas[_name(entity.path)] = [];
  }
  for (final file in lib.listSync(recursive: true).whereType<File>()) {
    final path = _norm(file.path);
    if (!path.endsWith('.dart')) continue;
    if (path.contains('/core/')) {
      areas['core']!.add(file);
      continue;
    }
    final match = RegExp(r'/features/([^/]+)/').firstMatch(path);
    if (match != null) areas[match.group(1)!]?.add(file);
  }

  const headers = [
    'area', 'files', 'lines', 'setState', 'stateful', 'relImp', 'ctrl',
    'unAnnot', 'fsNum', 'presData', 'domImpure', 'svcCall', 'mpvApi',
  ];
  final rows = <List<String>>[headers];
  final totals = List<int>.filled(headers.length - 1, 0);
  final violations = <String>[];

  final sorted = areas.keys.toList()..sort();
  for (final name in sorted) {
    final files = areas[name]!;
    if (files.isEmpty && name != 'core') continue;
    var lines = 0, setState = 0, stateful = 0, relImp = 0, ctrl = 0;
    var unAnnot = 0, fsNum = 0, presData = 0, domImpure = 0, svcCall = 0;
    var mpvApi = 0;
    for (final file in files) {
      final path = _norm(file.path);
      final source = file.readAsStringSync();
      final code = _stripComments(source);
      lines += '\n'.allMatches(source).length + 1;
      final isGenerated = path.endsWith('injection_container.config.dart');
      setState += RegExp(r'\bsetState\s*\(').allMatches(code).length;
      stateful += RegExp(r'extends\s+StatefulWidget\b').allMatches(code).length;
      if (!isGenerated) {
        relImp += RegExp(r'''^\s*(?:import|export)\s+['"]\.''',
                multiLine: true)
            .allMatches(code)
            .length;
      }
      ctrl += RegExp(r'extends\s+(?:Bloc|Cubit)<').allMatches(code).length;
      if (!isGenerated) {
        unAnnot += RegExp(
                r'\bsl\.register(?:Singleton|LazySingleton|Factory)\b')
            .allMatches(code)
            .length;
      }
      fsNum += RegExp(r'fontSize\s*:\s*\d').allMatches(code).length;
      final isPresentation = path.contains('/presentation/');
      final isDomain = path.contains('/domain/');
      if (isPresentation) {
        final badImport = RegExp(
                r'''^\s*import\s+['"](?:package:dio/|package:filmcase/.*(?:/data/|api_client\.dart))''',
                multiLine: true)
            .hasMatch(code);
        if (badImport) presData++;
        // The page shell is the only presentation file allowed to read sl.
        final isShell = path.endsWith('_page.dart');
        if (!isShell && RegExp(r'\bsl<').hasMatch(code)) svcCall++;
      }
      if (isDomain &&
          RegExp(r'''^\s*import\s+['"](?:package:flutter/|package:dio/|dart:ui)''',
                  multiLine: true)
              .hasMatch(code)) {
        domImpure++;
      }
      if (!path.contains('/core/player/')) {
        mpvApi += RegExp(r'\bNativePlayer\b').allMatches(code).length;
      }
    }
    final values = [
      files.length, lines, setState, stateful, relImp, ctrl, unAnnot, fsNum,
      presData, domImpure, svcCall, mpvApi,
    ];
    for (var i = 0; i < values.length; i++) {
      totals[i] += values[i];
    }
    rows.add([name, ...values.map((v) => v.toString())]);
    final bad = <String>[];
    if (relImp > 0) bad.add('relImp=$relImp');
    if (unAnnot > 0) bad.add('unAnnot=$unAnnot');
    if (presData > 0) bad.add('presData=$presData');
    if (domImpure > 0) bad.add('domImpure=$domImpure');
    if (svcCall > 0) bad.add('svcCall=$svcCall');
    if (mpvApi > 0) bad.add('mpvApi=$mpvApi');
    if (bad.isNotEmpty) violations.add('$name: ${bad.join(', ')}');
  }
  rows.add(['TOTAL', ...totals.map((v) => v.toString())]);

  final widths = List<int>.generate(
      headers.length, (i) => rows.map((r) => r[i].length).reduce(_max));
  for (final row in rows) {
    final line = [
      for (var i = 0; i < row.length; i++)
        i == 0 ? row[i].padRight(widths[i]) : row[i].padLeft(widths[i]),
    ].join('  ');
    stdout.writeln(line);
  }
  if (violations.isNotEmpty) {
    stdout.writeln('\nViolations:\n  ${violations.join('\n  ')}');
  }
  if (strict &&
      (totals[4] > 0 || totals[6] > 0 || totals[8] > 0 || totals[9] > 0 ||
          totals[10] > 0 || totals[11] > 0)) {
    exitCode = 1;
  }
}

Directory _findLib() {
  final direct = Directory('lib');
  if (direct.existsSync()) return direct;
  final nested = Directory('flutter/lib');
  if (nested.existsSync()) return nested;
  stderr.writeln('lib/ not found. Run from the repo root or flutter/.');
  exit(2);
}

String _norm(String path) => path.replaceAll('\\', '/');
String _name(String path) =>
    _norm(path).split('/').where((s) => s.isNotEmpty).last;
int _max(int a, int b) => a > b ? a : b;

String _stripComments(String source) {
  final withoutBlocks = source.replaceAll(RegExp(r'/\*.*?\*/', dotAll: true), '');
  return withoutBlocks
      .replaceAll(RegExp(r'(?<!:)//[^\n]*'), '')
      .replaceAll(RegExp(r'''(?<![:\\])//[^\n]*'''), '');
}
