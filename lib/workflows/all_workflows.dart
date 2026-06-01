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
    stdout.write('\n====== Summary ======\n\n');
    for (final (workflow, result) in results) {
      print('${result.leadingBox} ${workflow.displayName}');
    }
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
  };
}
