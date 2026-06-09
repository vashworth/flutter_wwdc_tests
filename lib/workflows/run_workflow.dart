import 'dart:io';

import 'package:flutter_wwdc_tests/workflows/workflow.dart';

class IosRunWithNewAppWorkflow extends Workflow {
  IosRunWithNewAppWorkflow({required super.keystrokes, required super.device});

  @override
  WorkflowIdentifier get identifier => WorkflowIdentifier.iosRunWithNewApp;

  @override
  Future<WorkflowResult> run({
    required String output,
    bool verbose = false,
  }) async {
    start();
    final appName = 'ios_run_with_new_app';
    final outputFile = '$output/$appName.txt';
    final fileSink = await createOutputFile(outputFile);
    if (fileSink == null) {
      return WorkflowResult.skipped;
    }

    final tempDirPath = '$output/temp';
    final tempDir = Directory(tempDirPath);
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
    tempDir.createSync(recursive: true);
    try {
      final createProcess = await startProcess(
        command: 'flutter',
        arguments: ['create', appName, if (verbose) '--verbose'],
        fileSink: fileSink,
        workingDirectory: tempDirPath,
      );
      final createExitCode = await createProcess.exitCode;
      if (createExitCode != 0) {
        await fileSink.close();
        return WorkflowResult.failed;
      }
      final mainDartFile = File('$tempDirPath/$appName/lib/main.dart');
      final mainDartContent = mainDartFile.readAsStringSync();

      // Wait until successfully launched
      bool failedCheckIn = false;
      final runProcess = await startProcess(
        command: 'flutter',
        arguments: ['run', '-d', device!.id, if (verbose) '--verbose'],
        fileSink: fileSink,
        workingDirectory: '$tempDirPath/$appName',
        onStdout: (process, data) async {
          if (data.contains('The Flutter DevTools debugger and profiler')) {
            final response = await checkIn();
            if (!response) {
              failedCheckIn = true;
              process.kill();
            } else {
              final response = await checkIn(
                question:
                    'Push the increment button one or more times. Does everything look correct? (y/n) ',
              );
              if (!response) {
                failedCheckIn = true;
                process.kill();
              } else {
                stdout.write('\n 👉 Performing hot reload\n\n');
                mainDartFile.writeAsStringSync(
                  mainDartContent.replaceAll(
                    'Flutter Demo Home Page',
                    'Hot Reload Test',
                  ),
                );
                process.stdin.write('r');
              }
            }
          }

          // Verify hot reload
          if (data.contains('Reloaded ')) {
            final response = await checkIn(
              question: 'Did the title change to "Hot Reload Test"? (y/n) ',
            );
            if (!response) {
              failedCheckIn = true;
              process.kill();
            } else {
              stdout.write('\n 👉 Performing hot restart\n\n');
              process.stdin.write('R');
            }
          }

          // Verify hot restart
          if (data.contains('Restarted application ')) {
            final response = await checkIn(
              question: 'Did the count reset to 0? (y/n) ',
            );
            if (!response) {
              failedCheckIn = true;
              process.kill();
            } else {
              stdout.write('\n 👉 Terminating app\n\n');
              process.stdin.write('q');
            }
          }
        },
      );
      final runExitCode = await runProcess.exitCode;
      await fileSink.close();
      if (runExitCode != 0) {
        return WorkflowResult.failed;
      }
      if (failedCheckIn) {
        return WorkflowResult.failed;
      }

      end(outputFile);
      return WorkflowResult.success;
    } finally {
      cleanup(uninstallAppPath: '$tempDirPath/$appName');
    }
  }
}

class IosRunWithFlutterGalleryWorkflow extends Workflow {
  IosRunWithFlutterGalleryWorkflow({
    required super.keystrokes,
    required super.device,
  });

  @override
  WorkflowIdentifier get identifier =>
      WorkflowIdentifier.iosRunWithFlutterGallery;

  @override
  Future<WorkflowResult> run({
    required String output,
    bool verbose = false,
  }) async {
    start();

    final envPath = Platform.environment['FLUTTER_ROOT'];
    final flutterGalleryPath = '$envPath/dev/integration_tests/flutter_gallery';
    if (envPath == null || !Directory(flutterGalleryPath).existsSync()) {
      print('Could not find Flutter repository at $flutterGalleryPath');
      return WorkflowResult.skipped;
    }

    final outputFile = '$output/ios_run_with_flutter_gallery.txt';
    final fileSink = await createOutputFile(outputFile);
    if (fileSink == null) {
      return WorkflowResult.skipped;
    }
    final mainDartFile = File('$flutterGalleryPath/lib/gallery/home.dart');
    final mainDartContent = mainDartFile.readAsStringSync();

    try {
      Process.runSync('flutter', [
        'clean',
      ], workingDirectory: flutterGalleryPath);

      // Wait until successfully launched
      bool failedCheckIn = false;
      final runProcess = await startProcess(
        command: 'flutter',
        arguments: ['run', '-d', device!.id, if (verbose) '--verbose'],
        fileSink: fileSink,
        workingDirectory: flutterGalleryPath,
        onStdout: (process, data) async {
          if (data.contains('The Flutter DevTools debugger and profiler')) {
            final response = await checkIn();
            if (!response) {
              failedCheckIn = true;
              process.kill();
            } else {
              final response = await checkIn(
                question:
                    'Click around the app. Does everything look correct? (y/n) ',
              );
              if (!response) {
                failedCheckIn = true;
                process.kill();
              } else {
                stdout.write('\n 👉 Performing hot reload\n\n');
                mainDartFile.writeAsStringSync(
                  mainDartContent.replaceAll("'Options'", "'Hot Reload Test'"),
                );
                process.stdin.write('r');
              }
            }
          }

          // Verify hot reload
          if (data.contains('Reloaded ')) {
            final response = await checkIn(
              question:
                  'Click the hamburger menu icon in the top right. Did the title of the menu change to "Hot Reload Test"? (y/n) ',
            );
            if (!response) {
              failedCheckIn = true;
              process.kill();
            } else {
              stdout.write('\n 👉 Performing hot restart\n\n');
              process.stdin.write('R');
            }
          }

          // Verify hot restart
          if (data.contains('Restarted application ')) {
            final response = await checkIn(
              question: 'Did the menu close? (y/n) ',
            );
            if (!response) {
              failedCheckIn = true;
              process.kill();
            } else {
              stdout.write('\n 👉 Terminating app\n\n');
              process.stdin.write('q');
            }
          }
        },
      );
      final runExitCode = await runProcess.exitCode;
      await fileSink.close();
      if (runExitCode != 0) {
        return WorkflowResult.failed;
      }
      if (failedCheckIn) {
        return WorkflowResult.failed;
      }

      end(outputFile);
      return WorkflowResult.success;
    } finally {
      mainDartFile.writeAsStringSync(
        mainDartContent.replaceAll("'Hot Reload Test'", "'Options'"),
      );
      cleanup(uninstallAppPath: flutterGalleryPath);
    }
  }
}

class MacosRunWithNewAppWorkflow extends Workflow {
  MacosRunWithNewAppWorkflow({required super.keystrokes});

  @override
  WorkflowIdentifier get identifier => WorkflowIdentifier.macosRunWithNewApp;

  @override
  Future<WorkflowResult> run({
    required String output,
    bool verbose = false,
  }) async {
    start();
    final appName = 'macos_run_with_new_app';
    final outputFile = '$output/$appName.txt';
    final fileSink = await createOutputFile(outputFile);
    if (fileSink == null) {
      return WorkflowResult.skipped;
    }

    final tempDirPath = '$output/temp';
    final tempDir = Directory(tempDirPath);
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
    tempDir.createSync(recursive: true);
    try {
      final createProcess = await startProcess(
        command: 'flutter',
        arguments: ['create', appName, if (verbose) '--verbose'],
        fileSink: fileSink,
        workingDirectory: tempDirPath,
      );
      final createExitCode = await createProcess.exitCode;
      if (createExitCode != 0) {
        await fileSink.close();
        return WorkflowResult.failed;
      }
      final mainDartFile = File('$tempDirPath/$appName/lib/main.dart');
      final mainDartContent = mainDartFile.readAsStringSync();

      // Wait until successfully launched
      bool failedCheckIn = false;
      final runProcess = await startProcess(
        command: 'flutter',
        arguments: ['run', '-d', 'macos', if (verbose) '--verbose'],
        fileSink: fileSink,
        workingDirectory: '$tempDirPath/$appName',
        onStdout: (process, data) async {
          if (data.contains('The Flutter DevTools debugger and profiler')) {
            final response = await checkIn();
            if (!response) {
              failedCheckIn = true;
              process.kill();
            } else {
              final response = await checkIn(
                question:
                    'Push the increment button one or more times. Does everything look correct? (y/n) ',
              );
              if (!response) {
                failedCheckIn = true;
                process.kill();
              } else {
                stdout.write('\n 👉 Performing hot reload\n\n');
                mainDartFile.writeAsStringSync(
                  mainDartContent.replaceAll(
                    'Flutter Demo Home Page',
                    'Hot Reload Test',
                  ),
                );
                process.stdin.write('r');
              }
            }
          }

          // Verify hot reload
          if (data.contains('Reloaded ')) {
            final response = await checkIn(
              question: 'Did the title change to "Hot Reload Test"? (y/n) ',
            );
            if (!response) {
              failedCheckIn = true;
              process.kill();
            } else {
              stdout.write('\n 👉 Performing hot restart\n\n');
              process.stdin.write('R');
            }
          }

          // Verify hot restart
          if (data.contains('Restarted application ')) {
            final response = await checkIn(
              question: 'Did the count reset to 0? (y/n) ',
            );
            if (!response) {
              failedCheckIn = true;
              process.kill();
            } else {
              stdout.write('\n 👉 Terminating app\n\n');
              process.stdin.write('q');
            }
          }
        },
      );
      final runExitCode = await runProcess.exitCode;
      await fileSink.close();
      if (runExitCode != 0) {
        return WorkflowResult.failed;
      }
      if (failedCheckIn) {
        return WorkflowResult.failed;
      }

      end(outputFile);
      return WorkflowResult.success;
    } finally {
      cleanup();
    }
  }
}

class MacosRunWithFlutterGalleryWorkflow extends Workflow {
  MacosRunWithFlutterGalleryWorkflow({required super.keystrokes});

  @override
  WorkflowIdentifier get identifier =>
      WorkflowIdentifier.macosRunWithFlutterGallery;

  @override
  Future<WorkflowResult> run({
    required String output,
    bool verbose = false,
  }) async {
    start();

    final envPath = Platform.environment['FLUTTER_ROOT'];
    final flutterGalleryPath = '$envPath/dev/integration_tests/flutter_gallery';
    if (envPath == null || !Directory(flutterGalleryPath).existsSync()) {
      print('Could not find Flutter repository at $flutterGalleryPath');
      return WorkflowResult.skipped;
    }

    final outputFile = '$output/macos_run_with_flutter_gallery.txt';
    final fileSink = await createOutputFile(outputFile);
    if (fileSink == null) {
      return WorkflowResult.skipped;
    }
    final mainDartFile = File('$flutterGalleryPath/lib/gallery/home.dart');
    final mainDartContent = mainDartFile.readAsStringSync();
    try {
      Process.runSync('flutter', [
        'clean',
      ], workingDirectory: flutterGalleryPath);

      // Wait until successfully launched
      bool failedCheckIn = false;
      final runProcess = await startProcess(
        command: 'flutter',
        arguments: ['run', '-d', 'macos', if (verbose) '--verbose'],
        fileSink: fileSink,
        workingDirectory: flutterGalleryPath,
        onStdout: (process, data) async {
          if (data.contains('The Flutter DevTools debugger and profiler')) {
            final response = await checkIn();
            if (!response) {
              failedCheckIn = true;
              process.kill();
            } else {
              final response = await checkIn(
                question:
                    'Click around the app. Does everything look correct? (y/n) ',
              );
              if (!response) {
                failedCheckIn = true;
                process.kill();
              } else {
                stdout.write('\n 👉 Performing hot reload\n\n');
                mainDartFile.writeAsStringSync(
                  mainDartContent.replaceAll("'Options'", "'Hot Reload Test'"),
                );
                process.stdin.write('r');
              }
            }
          }

          // Verify hot reload
          if (data.contains('Reloaded ')) {
            final response = await checkIn(
              question:
                  'Click the hamburger menu icon in the top right. Did the title of the menu change to "Hot Reload Test"? (y/n) ',
            );
            if (!response) {
              failedCheckIn = true;
              process.kill();
            } else {
              stdout.write('\n 👉 Performing hot restart\n\n');
              process.stdin.write('R');
            }
          }

          // Verify hot restart
          if (data.contains('Restarted application ')) {
            final response = await checkIn(
              question: 'Did the menu close? (y/n) ',
            );
            if (!response) {
              failedCheckIn = true;
              process.kill();
            } else {
              stdout.write('\n 👉 Terminating app\n\n');
              process.stdin.write('q');
            }
          }
        },
      );
      final runExitCode = await runProcess.exitCode;
      await fileSink.close();
      if (runExitCode != 0) {
        return WorkflowResult.failed;
      }
      if (failedCheckIn) {
        return WorkflowResult.failed;
      }

      end(outputFile);
      return WorkflowResult.success;
    } finally {
      mainDartFile.writeAsStringSync(
        mainDartContent.replaceAll("'Hot Reload Test'", "'Options'"),
      );
      cleanup();
    }
  }
}
