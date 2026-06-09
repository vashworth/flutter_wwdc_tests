import 'dart:async';
import 'dart:io';

import 'package:flutter_wwdc_tests/workflows/workflow.dart';

class IosAttachWithNewAppWorkflow extends Workflow {
  IosAttachWithNewAppWorkflow({
    required super.keystrokes,
    required super.device,
  });

  @override
  WorkflowIdentifier get identifier => WorkflowIdentifier.iosAttachWithNewApp;

  @override
  Future<WorkflowResult> run({
    required String output,
    bool verbose = false,
  }) async {
    start();
    final appName = 'ios_attach_with_new_app';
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

      final openProcess = await startProcess(
        command: 'open',
        arguments: ['$tempDirPath/$appName/ios/Runner.xcworkspace'],
        fileSink: fileSink,
      );
      final openExitCode = await openProcess.exitCode;
      if (openExitCode != 0) {
        await fileSink.close();
        return WorkflowResult.failed;
      }
      final response = await checkIn(
        question: 'Wait a few seconds. Did the project open in Xcode? (y/n) ',
      );
      if (!response) {
        await fileSink.close();
        return WorkflowResult.failed;
      }

      final response2 = await checkIn(
        question:
            'Select a device and push the Run button. Does the app build and launch? (y/n) ',
      );
      if (!response2) {
        await fileSink.close();
        return WorkflowResult.failed;
      }

      final mainDartFile = File('$tempDirPath/$appName/lib/main.dart');
      final mainDartContent = mainDartFile.readAsStringSync();

      // Wait until successfully launched
      bool failedCheckIn = false;
      bool timedOut = false;
      Timer? timer;

      final runProcess = await startProcess(
        command: 'flutter',
        arguments: ['attach', '-d', device!.id, if (verbose) '--verbose'],
        fileSink: fileSink,
        workingDirectory: '$tempDirPath/$appName',
        onStdout: (process, data) async {
          if (data.contains('The Flutter DevTools debugger and profiler')) {
            timer?.cancel();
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

      timer = Timer(const Duration(minutes: 1), () {
        printToFileAndStdout(
          fileSink,
          '\n[TIMEOUT] flutter attach did not connect within 1 minute. Failing.\n',
        );
        timedOut = true;
        runProcess.kill();
      });

      final runExitCode = await runProcess.exitCode;
      timer.cancel();
      await fileSink.close();
      if (runExitCode != 0) {
        return WorkflowResult.failed;
      }
      if (failedCheckIn || timedOut) {
        return WorkflowResult.failed;
      }

      end(outputFile);
      return WorkflowResult.success;
    } finally {
      cleanup(uninstallAppPath: '$tempDirPath/$appName');
    }
  }
}

class IosAttachWithFlutterGalleryWorkflow extends Workflow {
  IosAttachWithFlutterGalleryWorkflow({
    required super.keystrokes,
    required super.device,
  });

  @override
  WorkflowIdentifier get identifier =>
      WorkflowIdentifier.iosAttachWithFlutterGallery;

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

    final outputFile = '$output/ios_attach_with_flutter_gallery.txt';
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
      Process.runSync('flutter', [
        'build',
        'ios',
        '--config-only',
      ], workingDirectory: flutterGalleryPath);

      final openProcess = await startProcess(
        command: 'open',
        arguments: ['$flutterGalleryPath/ios/Runner.xcworkspace'],
        fileSink: fileSink,
      );
      final openExitCode = await openProcess.exitCode;
      if (openExitCode != 0) {
        await fileSink.close();
        return WorkflowResult.failed;
      }
      final response = await checkIn(
        question: 'Wait a few seconds. Did the project open in Xcode? (y/n) ',
      );
      if (!response) {
        await fileSink.close();
        return WorkflowResult.failed;
      }

      final response2 = await checkIn(
        question:
            'Select a device and push the Run button. Does the app build and launch? (y/n) ',
      );
      if (!response2) {
        await fileSink.close();
        return WorkflowResult.failed;
      }

      bool failedCheckIn = false;
      bool timedOut = false;
      Timer? timer;

      final runProcess = await startProcess(
        command: 'flutter',
        arguments: ['attach', '-d', device!.id, if (verbose) '--verbose'],
        fileSink: fileSink,
        workingDirectory: flutterGalleryPath,
        onStdout: (process, data) async {
          if (data.contains('The Flutter DevTools debugger and profiler')) {
            timer?.cancel();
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
                stdout.write('\n 👉 Performing hot restart\n\n');
                mainDartFile.writeAsStringSync(
                  mainDartContent.replaceAll("'Options'", "'Hot Reload Test'"),
                );
                process.stdin.write('R');
              }
            }
          }

          if (data.contains('Restarted application ')) {
            final response = await checkIn(
              question:
                  'Click the hamburger menu icon in the top right. Did the title of the menu change to "Hot Reload Test"? (y/n) ',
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

      timer = Timer(const Duration(minutes: 1), () {
        stdout.write(
          '\n[TIMEOUT] flutter attach did not connect within 1 minute. Failing.\n',
        );
        timedOut = true;
        runProcess.kill();
      });

      final runExitCode = await runProcess.exitCode;
      timer.cancel();
      await fileSink.close();
      if (runExitCode != 0) {
        return WorkflowResult.failed;
      }
      if (failedCheckIn || timedOut) {
        return WorkflowResult.failed;
      }

      end(outputFile);
      return WorkflowResult.success;
    } finally {
      mainDartFile.writeAsStringSync(mainDartContent);
      cleanup(uninstallAppPath: flutterGalleryPath);
    }
  }
}

class MacosAttachWithNewAppWorkflow extends Workflow {
  MacosAttachWithNewAppWorkflow({required super.keystrokes});

  @override
  WorkflowIdentifier get identifier => WorkflowIdentifier.macosAttachWithNewApp;

  @override
  Future<WorkflowResult> run({
    required String output,
    bool verbose = false,
  }) async {
    start();
    final appName = 'macos_attach_with_new_app';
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

      final openProcess = await startProcess(
        command: 'open',
        arguments: ['-F', '$tempDirPath/$appName/macos/Runner.xcworkspace'],
        fileSink: fileSink,
      );
      final openExitCode = await openProcess.exitCode;
      if (openExitCode != 0) {
        await fileSink.close();
        return WorkflowResult.failed;
      }
      final response = await checkIn(
        question: 'Wait a few seconds. Did the project open in Xcode? (y/n) ',
      );
      if (!response) {
        await fileSink.close();
        return WorkflowResult.failed;
      }

      final response2 = await checkIn(
        question:
            'Select a device (macOS) and push the Run button. Does the app build and launch? (y/n) ',
      );
      if (!response2) {
        await fileSink.close();
        return WorkflowResult.failed;
      }

      final mainDartFile = File('$tempDirPath/$appName/lib/main.dart');
      final mainDartContent = mainDartFile.readAsStringSync();

      bool failedCheckIn = false;
      bool timedOut = false;
      Timer? timer;

      final runProcess = await startProcess(
        command: 'flutter',
        arguments: ['attach', '-d', 'macos', if (verbose) '--verbose'],
        fileSink: fileSink,
        workingDirectory: '$tempDirPath/$appName',
        onStdout: (process, data) async {
          if (data.contains('The Flutter DevTools debugger and profiler')) {
            timer?.cancel();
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

      timer = Timer(const Duration(minutes: 1), () {
        stdout.write(
          '\n[TIMEOUT] flutter attach did not connect within 1 minute. Failing.\n',
        );
        timedOut = true;
        runProcess.kill();
      });

      final runExitCode = await runProcess.exitCode;
      timer.cancel();
      await fileSink.close();
      if (runExitCode != 0) {
        return WorkflowResult.failed;
      }
      if (failedCheckIn || timedOut) {
        return WorkflowResult.failed;
      }

      end(outputFile);
      return WorkflowResult.success;
    } finally {
      cleanup();
    }
  }
}

class MacosAttachWithFlutterGalleryWorkflow extends Workflow {
  MacosAttachWithFlutterGalleryWorkflow({required super.keystrokes});

  @override
  WorkflowIdentifier get identifier =>
      WorkflowIdentifier.macosAttachWithFlutterGallery;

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

    final outputFile = '$output/macos_attach_with_flutter_gallery.txt';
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
      Process.runSync('flutter', [
        'build',
        'macos',
        '--config-only',
      ], workingDirectory: flutterGalleryPath);

      final openProcess = await startProcess(
        command: 'open',
        arguments: ['$flutterGalleryPath/macos/Runner.xcworkspace'],
        fileSink: fileSink,
      );
      final openExitCode = await openProcess.exitCode;
      if (openExitCode != 0) {
        await fileSink.close();
        return WorkflowResult.failed;
      }
      final response = await checkIn(
        question: 'Wait a few seconds. Did the project open in Xcode? (y/n) ',
      );
      if (!response) {
        await fileSink.close();
        return WorkflowResult.failed;
      }

      final response2 = await checkIn(
        question:
            'Select a device (macOS) and push the Run button. Does the app build and launch? (y/n) ',
      );
      if (!response2) {
        await fileSink.close();
        return WorkflowResult.failed;
      }

      bool failedCheckIn = false;
      bool timedOut = false;
      Timer? timer;

      final runProcess = await startProcess(
        command: 'flutter',
        arguments: ['attach', '-d', 'macos', if (verbose) '--verbose'],
        fileSink: fileSink,
        workingDirectory: flutterGalleryPath,
        onStdout: (process, data) async {
          if (data.contains('The Flutter DevTools debugger and profiler')) {
            timer?.cancel();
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
                stdout.write('\n 👉 Performing hot restart\n\n');
                mainDartFile.writeAsStringSync(
                  mainDartContent.replaceAll("'Options'", "'Hot Reload Test'"),
                );
                process.stdin.write('R');
              }
            }
          }

          if (data.contains('Restarted application ')) {
            final response = await checkIn(
              question:
                  'Click the hamburger menu icon in the top right. Did the title of the menu change to "Hot Reload Test"? (y/n) ',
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

      timer = Timer(const Duration(minutes: 1), () {
        stdout.write(
          '\n[TIMEOUT] flutter attach did not connect within 1 minute. Failing.\n',
        );
        timedOut = true;
        runProcess.kill();
      });

      final runExitCode = await runProcess.exitCode;
      timer.cancel();
      await fileSink.close();
      if (runExitCode != 0) {
        return WorkflowResult.failed;
      }
      if (failedCheckIn || timedOut) {
        return WorkflowResult.failed;
      }

      end(outputFile);
      return WorkflowResult.success;
    } finally {
      mainDartFile.writeAsStringSync(mainDartContent);
      cleanup();
    }
  }
}
