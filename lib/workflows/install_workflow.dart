import 'dart:io';

import 'package:flutter_wwdc_tests/workflows/workflow.dart';

class IosBuildInstallWithNewAppWorkflow extends Workflow {
  IosBuildInstallWithNewAppWorkflow({
    required super.keystrokes,
    required super.device,
  });

  @override
  WorkflowIdentifier get identifier =>
      WorkflowIdentifier.iosBuildInstallWithNewApp;

  @override
  Future<WorkflowResult> run({
    required String output,
    bool verbose = false,
  }) async {
    start();
    final appName = 'ios_install_with_new_app';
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
        arguments: ['create', appName],
        fileSink: fileSink,
        workingDirectory: tempDirPath,
      );
      final createExitCode = await createProcess.exitCode;
      if (createExitCode != 0) {
        await fileSink.close();
        return WorkflowResult.failed;
      }

      final buildProcess = await startProcess(
        command: 'flutter',
        arguments: [
          'build',
          'ios',
          '--debug',
          '-d',
          device!.id,
          if (verbose) '--verbose',
        ],
        fileSink: fileSink,
        workingDirectory: '$tempDirPath/$appName',
      );
      final buildExitCode = await buildProcess.exitCode;
      if (buildExitCode != 0) {
        await fileSink.close();
        return WorkflowResult.failed;
      }

      final installProcess = await startProcess(
        command: 'flutter',
        arguments: ['install', '-d', device!.id, if (verbose) '--verbose'],
        fileSink: fileSink,
        workingDirectory: '$tempDirPath/$appName',
      );
      final installExitCode = await installProcess.exitCode;
      if (installExitCode != 0) {
        await fileSink.close();
        return WorkflowResult.failed;
      }
      await fileSink.close();
      end(outputFile);
      final response = await checkIn(question: 'Did the app install? (y/n) ');
      return response ? WorkflowResult.success : WorkflowResult.failed;
    } finally {
      cleanup(uninstallAppPath: '$tempDirPath/$appName');
    }
  }
}

class IosBuildInstallWithFlutterGalleryWorkflow extends Workflow {
  IosBuildInstallWithFlutterGalleryWorkflow({
    required super.keystrokes,
    required super.device,
  });

  @override
  WorkflowIdentifier get identifier =>
      WorkflowIdentifier.iosBuildInstallWithFlutterGallery;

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

    final outputFile = '$output/ios_build_install_with_flutter_gallery.txt';
    final fileSink = await createOutputFile(outputFile);
    if (fileSink == null) {
      return WorkflowResult.skipped;
    }

    try {
      Process.runSync('flutter', [
        'clean',
      ], workingDirectory: flutterGalleryPath);

      final buildProcess = await startProcess(
        command: 'flutter',
        arguments: [
          'build',
          'ios',
          '--debug',
          '-d',
          device!.id,
          if (verbose) '--verbose',
        ],
        fileSink: fileSink,
        workingDirectory: flutterGalleryPath,
      );
      final buildExitCode = await buildProcess.exitCode;
      if (buildExitCode != 0) {
        await fileSink.close();
        return WorkflowResult.failed;
      }

      final installProcess = await startProcess(
        command: 'flutter',
        arguments: ['install', '-d', device!.id, if (verbose) '--verbose'],
        fileSink: fileSink,
        workingDirectory: flutterGalleryPath,
      );
      final installExitCode = await installProcess.exitCode;
      if (installExitCode != 0) {
        await fileSink.close();
        return WorkflowResult.failed;
      }

      await fileSink.close();
      end(outputFile);
      final response = await checkIn(question: 'Did the app install? (y/n) ');
      return response ? WorkflowResult.success : WorkflowResult.failed;
    } finally {
      cleanup(uninstallAppPath: flutterGalleryPath);
    }
  }
}
