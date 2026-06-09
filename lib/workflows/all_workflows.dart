import 'dart:io';

import 'package:flutter_wwdc_tests/workflows/attach_workflow.dart';
import 'package:flutter_wwdc_tests/workflows/build_workflow.dart';
import 'package:flutter_wwdc_tests/workflows/install_workflow.dart';
import 'package:flutter_wwdc_tests/workflows/workflow.dart';

import 'device.dart';
import 'devices_workflow.dart';
import 'doctor_workflow.dart';
import 'run_workflow.dart';

class AllWorkflow extends Workflow {
  AllWorkflow({required super.keystrokes, required super.device});

  @override
  WorkflowIdentifier get identifier => WorkflowIdentifier.all;

  final List<(WorkflowIdentifier, WorkflowResult)> results = [];

  @override
  Future<WorkflowResult> run({
    required String output,
    bool verbose = false,
  }) async {
    for (final workflowId in WorkflowIdentifier.values) {
      if (workflowId == WorkflowIdentifier.all) {
        continue;
      }
      WorkflowResult result = await createWorkflow(
        id: workflowId,
        keystrokes: keystrokes,
        device: device,
      ).run(output: output, verbose: verbose);
      results.add((workflowId, result));
    }
    final hasFailed = results.any(
      (element) => element.$2 == WorkflowResult.failed,
    );
    return hasFailed ? WorkflowResult.failed : WorkflowResult.success;
  }

  @override
  void display(WorkflowResult result) {
    final xcodeVersion = Process.runSync('xcrun', ['xcodebuild', '-version']);
    final xcodeVersionOutput = xcodeVersion.stdout.toString().trim().split('\n').join(', ');

    final devices = Process.runSync('flutter', ['devices']);
    final deviceOutput = devices.stdout.toString().trim().split('\n').where((line) => line.contains(device!.id));

    stdout.write('\n====== Summary ======\n\n');
    for (final (workflow, result) in results) {
      print('${result.leadingBox} ${workflow.displayName}');
    }

    print('\n\nXcode version: $xcodeVersionOutput');
    print('Device: $deviceOutput');
  }
}

Workflow createWorkflow({
  required WorkflowIdentifier id,
  required Stream<String> keystrokes,
  required WorkflowDevice? device,
}) {
  return switch (id) {
    WorkflowIdentifier.all => AllWorkflow(
      keystrokes: keystrokes,
      device: device,
    ),
    WorkflowIdentifier.doctor => DoctorWorkflow(keystrokes: keystrokes),
    WorkflowIdentifier.devices => DevicesWorkflow(keystrokes: keystrokes),
    WorkflowIdentifier.iosRunWithNewApp => IosRunWithNewAppWorkflow(
      keystrokes: keystrokes,
      device: device,
    ),
    WorkflowIdentifier.iosBuildInstallWithNewApp =>
      IosBuildInstallWithNewAppWorkflow(keystrokes: keystrokes, device: device),
    WorkflowIdentifier.iosAttachWithNewApp => IosAttachWithNewAppWorkflow(
      keystrokes: keystrokes,
      device: device,
    ),
    WorkflowIdentifier.iosBuildWithNewAppCocoaPods =>
      IosBuildWithNewAppCocoaPodsWorkflow(keystrokes: keystrokes),
    WorkflowIdentifier.iosBuildWithNewAppSwiftPM =>
      IosBuildWithNewAppSwiftPMWorkflow(keystrokes: keystrokes),
    WorkflowIdentifier.iosBuildWithNewAppCocoaPodsSwiftPM =>
      IosBuildWithNewAppCocoaPodsSwiftPMWorkflow(keystrokes: keystrokes),
    WorkflowIdentifier.iosRunWithFlutterGallery =>
      IosRunWithFlutterGalleryWorkflow(keystrokes: keystrokes, device: device),
    WorkflowIdentifier.iosBuildInstallWithFlutterGallery =>
      IosBuildInstallWithFlutterGalleryWorkflow(keystrokes: keystrokes, device: device),
    WorkflowIdentifier.iosAttachWithFlutterGallery =>
      IosAttachWithFlutterGalleryWorkflow(keystrokes: keystrokes, device: device),
    WorkflowIdentifier.macosRunWithNewApp =>
      MacosRunWithNewAppWorkflow(keystrokes: keystrokes),
    WorkflowIdentifier.macosAttachWithNewApp =>
      MacosAttachWithNewAppWorkflow(keystrokes: keystrokes),
    WorkflowIdentifier.macosBuildWithNewAppCocoaPods =>
      MacosBuildWithNewAppCocoaPodsWorkflow(keystrokes: keystrokes),
    WorkflowIdentifier.macosBuildWithNewAppSwiftPM =>
      MacosBuildWithNewAppSwiftPMWorkflow(keystrokes: keystrokes),
    WorkflowIdentifier.macosBuildWithNewAppCocoaPodsSwiftPM =>
      MacosBuildWithNewAppCocoaPodsSwiftPMWorkflow(keystrokes: keystrokes),
    WorkflowIdentifier.macosRunWithFlutterGallery =>
      MacosRunWithFlutterGalleryWorkflow(keystrokes: keystrokes),
    WorkflowIdentifier.macosAttachWithFlutterGallery =>
      MacosAttachWithFlutterGalleryWorkflow(keystrokes: keystrokes),
  };
}
