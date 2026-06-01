import 'dart:io';

import 'package:flutter_wwdc_tests/workflows/workflow.dart';

class IosAttachWithNewAppWorkflow extends Workflow {
  IosAttachWithNewAppWorkflow({required super.keystrokes, required super.device});

  @override
  WorkflowIdentifier get identifier => WorkflowIdentifier.iosAttachWithNewApp;

  @override
  Future<WorkflowResult> run({required String output, bool verbose = false}) async {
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
      question: 'Did the project open in Xcode? (y/n) ',
    );
    if (!response) {
      await fileSink.close();
      return WorkflowResult.failed;
    }

    final response2 = await checkIn(
      question: 'Push the Run button. Does the app build and launch? (y/n) ',
    );
    if (!response2) {
      await fileSink.close();
      return WorkflowResult.failed;
    }

    final mainDartFile = File('$tempDirPath/$appName/lib/main.dart');
    final mainDartContent = mainDartFile.readAsStringSync();

    // Wait until successfully launched
    bool failedCheckIn = false;
    final runProcess = await startProcess(
      command: 'flutter',
      arguments: ['attach', '-d', device!.id, if (verbose) '--verbose'],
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
  }
}
