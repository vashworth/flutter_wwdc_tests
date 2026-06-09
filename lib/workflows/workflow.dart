import 'dart:convert';
import 'dart:io';

import 'package:flutter_wwdc_tests/workflows/device.dart';

const String ansiBlue = '\x1B[34m';
const String ansiReset = '\x1B[0m';

String colorize(String text, String colorCode) {
  if (stdout.supportsAnsiEscapes) {
    return '$colorCode$text$ansiReset';
  }
  return text;
}

enum WorkflowIdentifier {
  all('All', true),
  doctor('"flutter doctor"', false),
  devices('"flutter devices"', false),
  iosRunWithNewApp('"flutter run" with a newly created iOS app', true),
  iosBuildInstallWithNewApp(
    '"flutter build" and "flutter install" with a newly created iOS app',
    true,
  ),
  iosAttachWithNewApp('"flutter attach" with a newly created iOS app', true),
  iosBuildWithNewAppCocoaPods(
    '"flutter build" with a newly created iOS app with a CocoaPods-only plugin',
    false,
  ),
  iosBuildWithNewAppSwiftPM(
    '"flutter build" with a newly created iOS app with a SwiftPM plugin',
    false,
  ),
  iosBuildWithNewAppCocoaPodsSwiftPM(
    '"flutter build" with a newly created iOS app with a CocoaPods and SwiftPM plugin',
    false,
  ),
  iosRunWithFlutterGallery('"flutter run" with flutter_gallery iOS app', true),
  iosBuildInstallWithFlutterGallery(
    '"flutter build" and "flutter install" with flutter_gallery iOS app',
    true,
  ),
  iosAttachWithFlutterGallery(
    '"flutter attach" with flutter_gallery iOS app',
    true,
  ),
  macosRunWithNewApp('"flutter run" with a newly created macOS app', false),
  macosAttachWithNewApp(
    '"flutter attach" with a newly created macOS app',
    false,
  ),
  macosBuildWithNewAppCocoaPods(
    '"flutter build" with a newly created macOS app with a CocoaPods-only plugin',
    false,
  ),
  macosBuildWithNewAppSwiftPM(
    '"flutter build" with a newly created macOS app with a SwiftPM plugin',
    false,
  ),
  macosBuildWithNewAppCocoaPodsSwiftPM(
    '"flutter build" with a newly created macOS app with a CocoaPods and SwiftPM plugin',
    false,
  ),
  macosRunWithFlutterGallery(
    '"flutter run" with flutter_gallery macOS app',
    false,
  ),
  macosAttachWithFlutterGallery(
    '"flutter attach" with flutter_gallery macOS app',
    false,
  );

  const WorkflowIdentifier(this.displayName, this.requiresDevice);

  final String displayName;
  final bool requiresDevice;
}

enum WorkflowResult {
  success,
  failed,
  skipped;

  String get leadingBox => switch (this) {
    WorkflowResult.success => '\x1b[32m[✓]\x1b[0m',
    WorkflowResult.failed => '\x1b[31m[✗]\x1b[0m',
    WorkflowResult.skipped => '[-]',
  };
}

abstract class Workflow {
  final Stream<String> keystrokes;

  Workflow({required this.keystrokes, this.device});

  WorkflowIdentifier get identifier;

  WorkflowDevice? device;

  Future<WorkflowResult> run({required String output, bool verbose = false});

  void start() {
    clearScreen();
    stdout.write('\n\n====== Running ${identifier.displayName} ======\n\n');
  }

  Future<void> end(String outputFile) async {
    stdout.write('\n====== ${identifier.displayName} complete ======\n\n');
    stdout.write('Output saved to: $outputFile\n\n');
  }

  void printToFileAndStdout(IOSink fileSink, String text) {
    stdout.write(text);
    fileSink.write(text);
  }

  Future<void> cleanup({String? uninstallAppPath}) async {
    Process.runSync('killall', ['Xcode']);
    if (uninstallAppPath != null) {
      stdout.write('\n 👉 Uninstalling app\n\n');
      Process.runSync('flutter', [
        'install',
        '--uninstall-only',
        '-d',
        device!.id,
      ], workingDirectory: uninstallAppPath);
    }
  }

  Future<bool> respondsYes() async {
    final input = (await keystrokes.first).trim();
    return input.toLowerCase() == 'y';
  }

  void clearScreen() {
    stdout.write("\x1B[2J\x1B[0;0H");
  }

  void clearCurrentLine() {
    stdout.write('\x1B[2K\r');
  }

  void clearPreviousLine() {
    stdout.write('\x1b[1A\x1b[2K');
  }

  Future<bool> checkIn({
    String question = 'Does everything look correct? (y/n) ',
  }) async {
    stdout.write('\n${colorize('==== Check In ====', ansiBlue)}\n\n');
    stdout.write(colorize(question, ansiBlue));
    final response = await respondsYes();
    clearCurrentLine();
    clearPreviousLine();
    clearPreviousLine();
    clearPreviousLine();
    return response;
  }

  void display(WorkflowResult result) {
    stdout.write('\n====== Summary ======\n\n');
    print('${result.leadingBox} ${identifier.displayName}');
  }

  Future<IOSink?> createOutputFile(String outputFile) async {
    final file = File(outputFile);
    if (file.existsSync()) {
      stdout.write('[WARNING] Output file already exists: $outputFile\n');
      stdout.write('[WARNING] Overwrite? (y/n) ');

      final response = await respondsYes();
      clearCurrentLine();
      clearPreviousLine();
      if (!response) {
        return null;
      }
    } else {
      file.createSync(recursive: true);
    }
    return file.openWrite();
  }

  Future<Process> startProcess({
    required String command,
    required List<String> arguments,
    required IOSink fileSink,
    String? workingDirectory,
    void Function(Process process, String data)? onStdout,
    void Function(Process process, String data)? onStderr,
  }) async {
    final commandTitle = 'Executing: $command ${arguments.join(' ')}\n';
    stdout.write(commandTitle);
    fileSink.write(commandTitle);

    final process = await Process.start(
      command,
      arguments,
      workingDirectory: workingDirectory,
    );
    process.stdout.transform(utf8.decoder).listen((data) {
      stdout.write(data);
      fileSink.write('[stdout] $data');
      if (onStdout != null) {
        onStdout(process, data);
      }
    });
    process.stderr.transform(utf8.decoder).listen((data) {
      stderr.write(data);
      fileSink.write('[stderr] $data');
      if (onStderr != null) {
        onStderr(process, data);
      }
    });
    return process;
  }
}
