import 'package:flutter_wwdc_tests/workflows/workflow.dart';

class DevicesWorkflow extends Workflow {
  DevicesWorkflow({required super.keystrokes});

  @override
  WorkflowIdentifier get identifier => WorkflowIdentifier.devices;

  @override
  Future<WorkflowResult> run({
    required String output,
    bool verbose = false,
  }) async {
    start();
    final outputFile = '$output/devices.txt';
    final fileSink = await createOutputFile(outputFile);
    if (fileSink == null) {
      return WorkflowResult.skipped;
    }

    final process = await startProcess(
      command: 'flutter',
      arguments: ['devices', if (verbose) '--verbose'],
      fileSink: fileSink,
    );
    final exitCode = await process.exitCode;
    await fileSink.close();
    if (exitCode != 0) {
      return WorkflowResult.failed;
    }

    end(outputFile);
    final response = await checkIn();
    return response ? WorkflowResult.success : WorkflowResult.failed;
  }
}
