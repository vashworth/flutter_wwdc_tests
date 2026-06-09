import 'dart:convert';
import 'dart:io';

// ANSI colors for premium terminal output
const String ansiRed = '\x1B[31m';
const String ansiGreen = '\x1B[32m';
const String ansiCyan = '\x1B[36m';
const String ansiYellow = '\x1B[33m';
const String ansiBold = '\x1B[1m';
const String ansiReset = '\x1B[0m';

String colorize(String text, String colorCode) {
  if (stdout.supportsAnsiEscapes) {
    return '$colorCode$text$ansiReset';
  }
  return text;
}

class XcodeTool {
  final String name;
  final String executable;
  final List<String> arguments;

  const XcodeTool(this.name, this.executable, this.arguments);
}

const List<XcodeTool> xcodeTools = [
  XcodeTool('xcodebuild', 'xcodebuild', ['-help']),
  XcodeTool('xcrun', 'xcrun', ['--help']),
  XcodeTool('simctl', 'xcrun', ['simctl', 'help']),
  XcodeTool('xcode-select', 'xcode-select', ['--help']),
];

enum DiffType { unchanged, added, deleted }

class DiffResult {
  final DiffType type;
  final String text;
  final int? oldLineNum;
  final int? newLineNum;

  DiffResult(this.type, this.text, {this.oldLineNum, this.newLineNum});
}

/// Resolves the developer directory path.
/// If the path points to an Xcode.app bundle, resolves to Contents/Developer.
String? resolveDeveloperDir(String? path) {
  if (path == null) return null;

  var dir = Directory(path);
  if (!dir.existsSync()) {
    return null;
  }

  if (path.endsWith('.app') || path.endsWith('.app/')) {
    final devDir = Directory('${dir.path}/Contents/Developer');
    if (devDir.existsSync()) {
      return devDir.path;
    }
  }

  return dir.path;
}

/// Runs the help command for a tool and captures its combined stdout and stderr.
Future<String> getHelpOutput(String? developerDir, XcodeTool tool) async {
  final env = developerDir != null
      ? {'DEVELOPER_DIR': developerDir}
      : <String, String>{};
  try {
    final result = await Process.run(
      tool.executable,
      tool.arguments,
      environment: env,
    );
    return '${result.stdout}${result.stderr}';
  } catch (e) {
    return 'Error running ${tool.executable} ${tool.arguments.join(' ')}: $e';
  }
}

Future<String> getXcodeVersion(String? developerDir) async {
  final env = developerDir != null
      ? {'DEVELOPER_DIR': developerDir}
      : <String, String>{};
  try {
    final result = await Process.run('xcodebuild', [
      '-version',
    ], environment: env);
    return result.stdout
        .toString()
        .trim()
        .replaceAll('Xcode ', '')
        .replaceAll('Build version ', '')
        .replaceAll('\n', '-');
  } catch (e) {
    return 'Error running xcodebuild -version: $e';
  }
}

/// Computes the difference between old and new lines using LCS.
List<DiffResult> computeDiff(List<String> oldLines, List<String> newLines) {
  final numOld = oldLines.length;
  final numNew = newLines.length;

  final lcs = List.generate(numOld + 1, (_) => List<int>.filled(numNew + 1, 0));

  for (int i = 1; i <= numOld; i++) {
    for (int j = 1; j <= numNew; j++) {
      if (oldLines[i - 1] == newLines[j - 1]) {
        lcs[i][j] = lcs[i - 1][j - 1] + 1;
      } else {
        lcs[i][j] = lcs[i - 1][j] > lcs[i][j - 1]
            ? lcs[i - 1][j]
            : lcs[i][j - 1];
      }
    }
  }

  final diff = <DiffResult>[];
  int i = numOld;
  int j = numNew;

  while (i > 0 || j > 0) {
    if (i > 0 && j > 0 && oldLines[i - 1] == newLines[j - 1]) {
      diff.add(
        DiffResult(
          DiffType.unchanged,
          oldLines[i - 1],
          oldLineNum: i,
          newLineNum: j,
        ),
      );
      i--;
      j--;
    } else if (j > 0 && (i == 0 || lcs[i][j - 1] >= lcs[i - 1][j])) {
      diff.add(DiffResult(DiffType.added, newLines[j - 1], newLineNum: j));
      j--;
    } else {
      diff.add(DiffResult(DiffType.deleted, oldLines[i - 1], oldLineNum: i));
      i--;
    }
  }

  return diff.reversed.toList();
}

/// Formats the diff results into a unified diff style with context lines.
String formatUnifiedDiff(List<DiffResult> diffs, {int contextSize = 3}) {
  final buffer = StringBuffer();

  final changeIndices = <int>[];
  for (int i = 0; i < diffs.length; i++) {
    if (diffs[i].type != DiffType.unchanged) {
      changeIndices.add(i);
    }
  }

  if (changeIndices.isEmpty) {
    return 'No differences found.\n';
  }

  final hunks = <List<int>>[];
  List<int>? currentHunk;

  for (final idx in changeIndices) {
    if (currentHunk == null) {
      currentHunk = [idx];
      hunks.add(currentHunk);
    } else {
      final lastIdx = currentHunk.last;
      if (idx - lastIdx <= contextSize * 2 + 1) {
        currentHunk.add(idx);
      } else {
        currentHunk = [idx];
        hunks.add(currentHunk);
      }
    }
  }

  for (final hunk in hunks) {
    final startIdx = hunk.first;
    final endIdx = hunk.last;

    final contextStart = (startIdx - contextSize).clamp(0, diffs.length - 1);
    final contextEnd = (endIdx + contextSize).clamp(0, diffs.length - 1);

    int? oldStart, newStart;
    int oldLength = 0, newLength = 0;

    for (int i = contextStart; i <= contextEnd; i++) {
      final d = diffs[i];
      if (d.type == DiffType.unchanged) {
        oldStart ??= d.oldLineNum;
        newStart ??= d.newLineNum;
        oldLength++;
        newLength++;
      } else if (d.type == DiffType.deleted) {
        oldStart ??= d.oldLineNum;
        oldLength++;
      } else if (d.type == DiffType.added) {
        newStart ??= d.newLineNum;
        newLength++;
      }
    }

    buffer.writeln(
      colorize(
        '@@ -${oldStart ?? 0},$oldLength +${newStart ?? 0},$newLength @@',
        ansiCyan,
      ),
    );

    for (int i = contextStart; i <= contextEnd; i++) {
      final d = diffs[i];
      switch (d.type) {
        case DiffType.unchanged:
          buffer.writeln('  ${d.text}');
        case DiffType.added:
          buffer.writeln(colorize('+ ${d.text}', ansiGreen));
        case DiffType.deleted:
          buffer.writeln(colorize('- ${d.text}', ansiRed));
      }
    }
  }

  return buffer.toString();
}

/// Executes the Xcode command line tool diff logic.
Future<void> runXcodeDiff({
  required String? oldPath,
  required String? newPath,
  required String toolName,
  required bool verbose,
}) async {
  if (oldPath == null && newPath == null) {
    stdout.writeln(
      colorize(
        'Error: You must specify at least one Xcode path using --old or --new.',
        ansiRed,
      ),
    );
    stdout.writeln(
      'Example: dart flutter_wwdc_tests.dart diff --old /Applications/Xcode_15.4.app',
    );
    return;
  }

  final oldDevDir = resolveDeveloperDir(oldPath);
  final newDevDir = resolveDeveloperDir(newPath);

  if (oldPath != null && oldDevDir == null) {
    stdout.writeln(
      colorize(
        'Error: Old Xcode path does not exist or is not a valid directory: $oldPath',
        ansiRed,
      ),
    );
    return;
  }
  if (newPath != null && newDevDir == null) {
    stdout.writeln(
      colorize(
        'Error: New Xcode path does not exist or is not a valid directory: $newPath',
        ansiRed,
      ),
    );
    return;
  }

  final toolsToRun = <XcodeTool>[];
  if (toolName.toLowerCase() == 'all') {
    toolsToRun.addAll(xcodeTools);
  } else {
    final tool = xcodeTools.firstWhere(
      (t) => t.name.toLowerCase() == toolName.toLowerCase(),
      orElse: () => XcodeTool(toolName, toolName, ['--help']),
    );
    toolsToRun.add(tool);
  }

  stdout.writeln(
    colorize('Comparing Xcode command line tools help statements...', ansiBold),
  );
  stdout.writeln(
    '  Old (Before): ${oldPath ?? 'Active Xcode (System Default)'}',
  );
  stdout.writeln(
    '  New (After) : ${newPath ?? 'Active Xcode (System Default)'}',
  );
  stdout.writeln('');

  for (final tool in toolsToRun) {
    stdout.writeln(
      colorize(
        '========================================================================',
        ansiCyan,
      ),
    );
    stdout.writeln(colorize(' Tool: ${tool.name}', ansiBold + ansiYellow));
    stdout.writeln(
      colorize(
        '========================================================================',
        ansiCyan,
      ),
    );

    if (verbose) {
      stdout.writeln('Running help command for ${tool.name}...');
    }

    final oldOutput = await getHelpOutput(oldDevDir, tool);
    final newOutput = await getHelpOutput(newDevDir, tool);

    final oldXcodeVersion = await getXcodeVersion(oldDevDir);
    final newXcodeVersion = await getXcodeVersion(newDevDir);
    final oldFile = File('help/$oldXcodeVersion/${tool.name}.txt');
    if (!oldFile.existsSync()) {
      oldFile.createSync(recursive: true);
      oldFile.writeAsStringSync(oldOutput);
    }

    final newFile = File('help/$newXcodeVersion/${tool.name}.txt');
    if (!newFile.existsSync()) {
      newFile.createSync(recursive: true);
      newFile.writeAsStringSync(newOutput);
    }

    if (verbose) {
      stdout.writeln('Old output length: ${oldOutput.length} characters');
      stdout.writeln('New output length: ${newOutput.length} characters');
    }

    final oldLines = const LineSplitter().convert(oldOutput);
    final newLines = const LineSplitter().convert(newOutput);

    final diffs = computeDiff(oldLines, newLines);
    final formattedDiff = formatUnifiedDiff(diffs);

    if (formattedDiff.trim() == 'No differences found.') {
      stdout.writeln(
        colorize('No differences found in help statement.', ansiGreen),
      );
    } else {
      stdout.write(formattedDiff);
    }
    stdout.writeln('');
  }
}
