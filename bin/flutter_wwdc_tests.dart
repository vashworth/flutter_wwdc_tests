import 'dart:convert';
import 'dart:io';

import 'package:args/args.dart';
import 'package:flutter_wwdc_tests/workflows/all_workflows.dart';
import 'package:flutter_wwdc_tests/workflows/device.dart';
import 'package:flutter_wwdc_tests/workflows/workflow.dart';
import 'package:flutter_wwdc_tests/xcode_diff.dart';

ArgParser buildParser() {
  final parser = ArgParser()
    ..addFlag(
      'help',
      abbr: 'h',
      negatable: false,
      help: 'Print this usage information.',
    );

  final testParser = ArgParser()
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

  final diffParser = ArgParser()
    ..addFlag(
      'help',
      abbr: 'h',
      negatable: false,
      help: 'Print this usage information.',
    )
    ..addOption(
      'old',
      abbr: 'o',
      help: 'The path to the old Xcode.app or Developer directory.',
    )
    ..addOption(
      'new',
      abbr: 'n',
      help: 'The path to the new Xcode.app or Developer directory.',
    )
    ..addOption(
      'tool',
      abbr: 't',
      help:
          'The Xcode command line tool to compare (xcodebuild, xcrun, simctl, xcode-select, swift, clang, all).',
      defaultsTo: 'all',
    )
    ..addFlag(
      'verbose',
      abbr: 'v',
      negatable: false,
      help: 'Show additional command output.',
    );

  return parser
    ..addCommand('test', testParser)
    ..addCommand('diff', diffParser);
}

void printUsage(ArgParser argParser) {
  print('Usage: dart flutter_wwdc_tests.dart <command> [arguments]');
  print('');
  print('Global options:');
  print(argParser.usage);
  print('');
  print('Available commands:');
  for (final command in argParser.commands.keys) {
    print('  $command      ${_getCommandDescription(command)}');
  }
}

String _getCommandDescription(String command) {
  switch (command) {
    case 'test':
      return 'Run workflow tests (interactive workflow selection).';
    case 'diff':
      return 'Compare differences between help statements of Xcode command line tools.';
    default:
      return '';
  }
}

void main(List<String> arguments) async {
  final parser = buildParser();
  final ArgResults args;
  try {
    args = parser.parse(arguments);
  } on FormatException catch (e) {
    print(e.message);
    printUsage(parser);
    exit(1);
  }

  // If no command is specified, or global help flag is set
  if (args['help'] as bool || args.command == null) {
    printUsage(parser);
    return;
  }

  final command = args.command!;

  // Handle command-specific help
  if (command['help'] as bool) {
    print('Usage: dart flutter_wwdc_tests.dart ${command.name} [arguments]');
    print(parser.commands[command.name]!.usage);
    return;
  }

  if (command.name == 'test') {
    final verbose = command['verbose'] as bool;
    final deviceId = command['device'] as String?;

    print('VERBOSE: $verbose');

    final output = 'output';

    final keystrokes = stdin
        .transform<String>(utf8.decoder)
        .asBroadcastStream();

    stdin.lineMode = false;

    try {
      Workflow? workflow = await _selectWorkflow(keystrokes, deviceId);
      if (workflow != null) {
        final result = await workflow.run(output: output, verbose: verbose);
        workflow.display(result);
      }
    } catch (e, stackTrace) {
      print(e);
      print(stackTrace);
    } finally {
      stdin.lineMode = true;
      exit(0);
    }
  } else if (command.name == 'diff') {
    final oldPath = command['old'] as String?;
    final newPath = command['new'] as String?;
    final toolName = command['tool'] as String;
    final verbose = command['verbose'] as bool;

    await runXcodeDiff(
      oldPath: oldPath,
      newPath: newPath,
      toolName: toolName,
      verbose: verbose,
    );
  }
}

Future<Workflow?> _selectWorkflow(
  Stream<String> keystrokes,
  String? deviceId,
) async {
  final workflows = WorkflowIdentifier.values;
  const pageSize = 9;
  final totalPages = (workflows.length / pageSize).ceil();
  int currentPage = 0;
  String? errorMessage;

  while (true) {
    // Clear screen and move cursor to top-left
    stdout.write('\x1B[2J\x1B[0;0H');

    // Header
    stdout.write('\x1b[36m==================================================\x1b[0m\n');
    stdout.write('\x1b[1;35m  Select a Workflow to Run\x1b[0m\n');
    stdout.write('\x1b[36m  [ Page ${currentPage + 1} of $totalPages ]\x1b[0m\n');
    stdout.write('\x1b[36m==================================================\x1b[0m\n');

    final startIndex = currentPage * pageSize;
    final endIndex = (startIndex + pageSize).clamp(0, workflows.length);
    final currentPageSize = endIndex - startIndex;

    for (int i = startIndex; i < endIndex; i++) {
      final itemNum = i - startIndex + 1;
      stdout.write('  \x1b[1;32m$itemNum\x1b[0m : ${workflows[i].displayName}\n');
    }

    stdout.write('\n\x1b[36mNavigation:\x1b[0m\n');
    stdout.write('  \x1b[1m[1-$currentPageSize]\x1b[0m Select');

    if (currentPage > 0) {
      stdout.write('  |  \x1b[1;33m[p]\x1b[0m Prev Page');
    }
    if (currentPage < totalPages - 1) {
      stdout.write('  |  \x1b[1;33m[n]\x1b[0m Next Page');
    }
    stdout.write('  |  \x1b[1;31m[q]\x1b[0m Quit\n');
    stdout.write('\x1b[36m==================================================\x1b[0m\n');

    if (errorMessage != null) {
      stdout.write('\x1b[1;31m$errorMessage\x1b[0m\n');
      errorMessage = null; // Clear it for next iteration
    }

    stdout.write('Choice: ');

    final input = (await keystrokes.first).trim().toLowerCase();

    if (input == 'q') {
      return null;
    } else if (input == 'p' && currentPage > 0) {
      currentPage--;
    } else if (input == 'n' && currentPage < totalPages - 1) {
      currentPage++;
    } else {
      final choice = int.tryParse(input);
      if (choice != null && choice >= 1 && choice <= currentPageSize) {
        final index = startIndex + choice - 1;
        final workflowId = workflows[index];

        WorkflowDevice? device;
        if (workflowId.requiresDevice) {
          if (deviceId == null) {
            stdout.write('\x1B[2J\x1B[0;0H');
            stdout.writeln(
              '\n\n\x1b[1;31mWorkflow requires a device, but none was specified. Please use the --device flag.\x1b[0m',
            );
            stdout.write('\nPress any key to return to menu...');
            await keystrokes.first;
            continue;
          }
          device = await WorkflowDevice.fromId(deviceId);
        }
        return createWorkflow(id: workflowId, keystrokes: keystrokes, device: device);
      } else {
        errorMessage = 'Invalid choice: "$input". Please try again.';
      }
    }
  }
}
