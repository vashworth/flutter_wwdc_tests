import 'dart:convert';
import 'dart:io';

import 'package:args/args.dart';
import 'package:flutter_wwdc_tests/workflows/all_workflows.dart';
import 'package:flutter_wwdc_tests/workflows/device.dart';
import 'package:flutter_wwdc_tests/workflows/workflow.dart';

ArgParser buildParser() {
  return ArgParser()
    ..addFlag(
      'help',
      abbr: 'h',
      negatable: false,
      help: 'Print this usage information.',
    )
    ..addOption(
      'device',
      abbr: 'd',
      help: 'The device to use for the workflow.',
    )
    ..addFlag(
      'verbose',
      abbr: 'v',
      negatable: false,
      help: 'Show additional command output.',
    );
}

void printUsage(ArgParser argParser) {
  print('Usage: dart flutter_wwdc_tests.dart <flags> [arguments]');
  print(argParser.usage);
}

void main(List<String> arguments) async {
  final parser = buildParser();
  final args = parser.parse(arguments);

  if (args['help'] as bool) {
    printUsage(parser);
    return;
  }

  final verbose = args['verbose'] as bool;
  final deviceId = args['device'] as String?;

  print('VERBOSE: $verbose');

  final output = 'output';

  final keystrokes = stdin.transform<String>(utf8.decoder).asBroadcastStream();

  stdin.lineMode = false;

  try {
    Workflow? workflow = await _selectWorkflow(keystrokes, deviceId);
    if (workflow != null) {
      final result = await workflow.run(output: output, verbose: verbose);
      workflow.display(result);
    }
  } finally {
    stdin.lineMode = true;
    exit(0);
  }
}

Future<Workflow?> _selectWorkflow(
  Stream<String> keystrokes,
  String? deviceId,
) async {
  stdout.write('Please select a workflow:\n');
  for (final (index, workflow) in WorkflowIdentifier.values.indexed) {
    stdout.write('  $index : ${workflow.displayName}\n');
  }
  stdout.write('  q : quit\n');
  final input = (await keystrokes.first).trim();
  if (input == 'q') {
    return null;
  }
  final index = int.parse(input);
  final workflowId = WorkflowIdentifier.values[index];

  WorkflowDevice? device;
  if (workflowId.requiresDevice) {
    if (deviceId == null) {
      stdout.writeln(
        "\n\nWorkflow requires a device, but none was specified. Please use the --device flag.",
      );
      return null;
    }
    device = await WorkflowDevice.fromId(deviceId);
  }
  return createWorkflow(id: workflowId, keystrokes: keystrokes, device: device);
}
