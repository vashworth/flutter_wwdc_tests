import 'dart:io';

import 'package:flutter_wwdc_tests/workflows/workflow.dart';

class IosBuildWithNewAppCocoaPodsWorkflow extends Workflow {
  IosBuildWithNewAppCocoaPodsWorkflow({required super.keystrokes});

  @override
  WorkflowIdentifier get identifier =>
      WorkflowIdentifier.iosBuildWithNewAppCocoaPods;

  @override
  Future<WorkflowResult> run({
    required String output,
    bool verbose = false,
  }) async {
    start();
    final appName = 'ios_build_with_new_app_cocoapods';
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
      arguments: ['create', appName],
      fileSink: fileSink,
      workingDirectory: tempDirPath,
    );
    final createExitCode = await createProcess.exitCode;
    if (createExitCode != 0) {
      await fileSink.close();
      return WorkflowResult.failed;
    }

    final pubAddProcess = await startProcess(
      command: 'flutter',
      arguments: ['pub', 'add', 'package_info'],
      fileSink: fileSink,
      workingDirectory: '$tempDirPath/$appName',
    );
    final pubAddExitCode = await pubAddProcess.exitCode;
    if (pubAddExitCode != 0) {
      await fileSink.close();
      return WorkflowResult.failed;
    }

    final buildProcess = await startProcess(
      command: 'flutter',
      arguments: ['build', 'ios', if (verbose) '--verbose'],
      fileSink: fileSink,
      workingDirectory: '$tempDirPath/$appName',
    );
    final buildExitCode = await buildProcess.exitCode;
    if (buildExitCode != 0) {
      await fileSink.close();
      return WorkflowResult.failed;
    }

    await fileSink.close();
    end(outputFile);
    return WorkflowResult.success;
  }
}

class IosBuildWithNewAppSwiftPMWorkflow extends Workflow {
  IosBuildWithNewAppSwiftPMWorkflow({required super.keystrokes});

  @override
  WorkflowIdentifier get identifier =>
      WorkflowIdentifier.iosBuildWithNewAppSwiftPM;

  @override
  Future<WorkflowResult> run({
    required String output,
    bool verbose = false,
  }) async {
    start();
    final appName = 'ios_build_with_new_app_swiftpm';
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
      arguments: ['create', appName],
      fileSink: fileSink,
      workingDirectory: tempDirPath,
    );
    final createExitCode = await createProcess.exitCode;
    if (createExitCode != 0) {
      await fileSink.close();
      return WorkflowResult.failed;
    }

    final pubAddProcess = await startProcess(
      command: 'flutter',
      arguments: ['pub', 'add', 'firebase_core'],
      fileSink: fileSink,
      workingDirectory: '$tempDirPath/$appName',
    );
    final pubAddExitCode = await pubAddProcess.exitCode;
    if (pubAddExitCode != 0) {
      await fileSink.close();
      return WorkflowResult.failed;
    }
    // firebase_core requires iOS 15
    File pbxproj = File(
      '$tempDirPath/$appName/ios/Runner.xcodeproj/project.pbxproj',
    );
    await pbxproj.writeAsString(
      pbxproj.readAsStringSync().replaceAll(
        'IPHONEOS_DEPLOYMENT_TARGET = 13.0;',
        'IPHONEOS_DEPLOYMENT_TARGET = 15.0;',
      ),
    );

    final buildProcess = await startProcess(
      command: 'flutter',
      arguments: ['build', 'ios', if (verbose) '--verbose'],
      fileSink: fileSink,
      workingDirectory: '$tempDirPath/$appName',
    );
    final buildExitCode = await buildProcess.exitCode;
    if (buildExitCode != 0) {
      await fileSink.close();
      return WorkflowResult.failed;
    }

    await fileSink.close();
    end(outputFile);
    return WorkflowResult.success;
  }
}

class IosBuildWithNewAppCocoaPodsSwiftPMWorkflow extends Workflow {
  IosBuildWithNewAppCocoaPodsSwiftPMWorkflow({required super.keystrokes});

  @override
  WorkflowIdentifier get identifier =>
      WorkflowIdentifier.iosBuildWithNewAppCocoaPodsSwiftPM;

  @override
  Future<WorkflowResult> run({
    required String output,
    bool verbose = false,
  }) async {
    start();
    final appName = 'ios_build_with_new_app_swiftpm_and_cocoapods';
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
      arguments: ['create', appName],
      fileSink: fileSink,
      workingDirectory: tempDirPath,
    );
    final createExitCode = await createProcess.exitCode;
    if (createExitCode != 0) {
      await fileSink.close();
      return WorkflowResult.failed;
    }

    final pubAddProcess = await startProcess(
      command: 'flutter',
      arguments: ['pub', 'add', 'firebase_core', 'package_info'],
      fileSink: fileSink,
      workingDirectory: '$tempDirPath/$appName',
    );
    final pubAddExitCode = await pubAddProcess.exitCode;
    if (pubAddExitCode != 0) {
      await fileSink.close();
      return WorkflowResult.failed;
    }

    // firebase_core requires iOS 15
    File pbxproj = File(
      '$tempDirPath/$appName/ios/Runner.xcodeproj/project.pbxproj',
    );
    await pbxproj.writeAsString(
      pbxproj.readAsStringSync().replaceAll(
        'IPHONEOS_DEPLOYMENT_TARGET = 13.0;',
        'IPHONEOS_DEPLOYMENT_TARGET = 15.0;',
      ),
    );

    final buildProcess = await startProcess(
      command: 'flutter',
      arguments: ['build', 'ios', if (verbose) '--verbose'],
      fileSink: fileSink,
      workingDirectory: '$tempDirPath/$appName',
    );
    final buildExitCode = await buildProcess.exitCode;
    if (buildExitCode != 0) {
      await fileSink.close();
      return WorkflowResult.failed;
    }

    await fileSink.close();
    end(outputFile);
    return WorkflowResult.success;
  }
}

class MacosBuildWithNewAppCocoaPodsWorkflow extends Workflow {
  MacosBuildWithNewAppCocoaPodsWorkflow({required super.keystrokes});

  @override
  WorkflowIdentifier get identifier =>
      WorkflowIdentifier.macosBuildWithNewAppCocoaPods;

  @override
  Future<WorkflowResult> run({
    required String output,
    bool verbose = false,
  }) async {
    start();
    final appName = 'macos_build_with_new_app_cocoapods';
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
      arguments: ['create', appName],
      fileSink: fileSink,
      workingDirectory: tempDirPath,
    );
    final createExitCode = await createProcess.exitCode;
    if (createExitCode != 0) {
      await fileSink.close();
      return WorkflowResult.failed;
    }

    final pubAddProcess = await startProcess(
      command: 'flutter',
      arguments: ['pub', 'add', 'package_info'],
      fileSink: fileSink,
      workingDirectory: '$tempDirPath/$appName',
    );
    final pubAddExitCode = await pubAddProcess.exitCode;
    if (pubAddExitCode != 0) {
      await fileSink.close();
      return WorkflowResult.failed;
    }

    final buildProcess = await startProcess(
      command: 'flutter',
      arguments: ['build', 'macos', if (verbose) '--verbose'],
      fileSink: fileSink,
      workingDirectory: '$tempDirPath/$appName',
    );
    final buildExitCode = await buildProcess.exitCode;
    if (buildExitCode != 0) {
      await fileSink.close();
      return WorkflowResult.failed;
    }

    await fileSink.close();
    end(outputFile);
    return WorkflowResult.success;
  }
}

class MacosBuildWithNewAppSwiftPMWorkflow extends Workflow {
  MacosBuildWithNewAppSwiftPMWorkflow({required super.keystrokes});

  @override
  WorkflowIdentifier get identifier =>
      WorkflowIdentifier.macosBuildWithNewAppSwiftPM;

  @override
  Future<WorkflowResult> run({
    required String output,
    bool verbose = false,
  }) async {
    start();
    final appName = 'macos_build_with_new_app_swiftpm';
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
      arguments: ['create', appName],
      fileSink: fileSink,
      workingDirectory: tempDirPath,
    );
    final createExitCode = await createProcess.exitCode;
    if (createExitCode != 0) {
      await fileSink.close();
      return WorkflowResult.failed;
    }

    final pubAddProcess = await startProcess(
      command: 'flutter',
      arguments: ['pub', 'add', 'firebase_core'],
      fileSink: fileSink,
      workingDirectory: '$tempDirPath/$appName',
    );
    final pubAddExitCode = await pubAddProcess.exitCode;
    if (pubAddExitCode != 0) {
      await fileSink.close();
      return WorkflowResult.failed;
    }

    //  // firebase_core requires iOS 15
    // File pbxproj = File(
    //   '$tempDirPath/$appName/ios/Runner.xcodeproj/project.pbxproj',
    // );
    // await pbxproj.writeAsString(
    //   pbxproj.readAsStringSync().replaceAll(
    //     'IPHONEOS_DEPLOYMENT_TARGET = 13.0;',
    //     'IPHONEOS_DEPLOYMENT_TARGET = 15.0;',
    //   ),
    // );

    final buildProcess = await startProcess(
      command: 'flutter',
      arguments: ['build', 'macos', if (verbose) '--verbose'],
      fileSink: fileSink,
      workingDirectory: '$tempDirPath/$appName',
    );
    final buildExitCode = await buildProcess.exitCode;
    if (buildExitCode != 0) {
      await fileSink.close();
      return WorkflowResult.failed;
    }

    await fileSink.close();
    end(outputFile);
    return WorkflowResult.success;
  }
}

class MacosBuildWithNewAppCocoaPodsSwiftPMWorkflow extends Workflow {
  MacosBuildWithNewAppCocoaPodsSwiftPMWorkflow({required super.keystrokes});

  @override
  WorkflowIdentifier get identifier =>
      WorkflowIdentifier.macosBuildWithNewAppCocoaPodsSwiftPM;

  @override
  Future<WorkflowResult> run({
    required String output,
    bool verbose = false,
  }) async {
    start();
    final appName = 'macos_build_with_new_app_swiftpm_and_cocoapods';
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
      arguments: ['create', appName],
      fileSink: fileSink,
      workingDirectory: tempDirPath,
    );
    final createExitCode = await createProcess.exitCode;
    if (createExitCode != 0) {
      await fileSink.close();
      return WorkflowResult.failed;
    }

    final pubAddProcess = await startProcess(
      command: 'flutter',
      arguments: ['pub', 'add', 'firebase_core', 'package_info'],
      fileSink: fileSink,
      workingDirectory: '$tempDirPath/$appName',
    );
    final pubAddExitCode = await pubAddProcess.exitCode;
    if (pubAddExitCode != 0) {
      await fileSink.close();
      return WorkflowResult.failed;
    }

     // firebase_core requires iOS 15
    File pbxproj = File(
      '$tempDirPath/$appName/ios/Runner.xcodeproj/project.pbxproj',
    );
    await pbxproj.writeAsString(
      pbxproj.readAsStringSync().replaceAll(
        'IPHONEOS_DEPLOYMENT_TARGET = 13.0;',
        'IPHONEOS_DEPLOYMENT_TARGET = 15.0;',
      ),
    );

    final buildProcess = await startProcess(
      command: 'flutter',
      arguments: ['build', 'macos', if (verbose) '--verbose'],
      fileSink: fileSink,
      workingDirectory: '$tempDirPath/$appName',
    );
    final buildExitCode = await buildProcess.exitCode;
    if (buildExitCode != 0) {
      await fileSink.close();
      return WorkflowResult.failed;
    }

    await fileSink.close();
    end(outputFile);
    return WorkflowResult.success;
  }
}
