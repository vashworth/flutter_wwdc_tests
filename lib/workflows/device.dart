import 'dart:io';

class WorkflowDevice {
  const WorkflowDevice({required this.id, required this.deviceType});

  final String id;
  final DeviceType deviceType;

  static Future<WorkflowDevice> fromId(String id) async {
    final physicalDevicesResult = await Process.run('xcrun', [
      'devicectl',
      'list',
      'devices',
      '-v',
    ]);
    if (physicalDevicesResult.stdout.toString().contains(id)) {
      return WorkflowDevice(id: id, deviceType: DeviceType.physical);
    }

    final simulatorDevicesResult = await Process.run('xcrun', [
      'simctl',
      'list',
      'devices',
      'booted',
    ]);

    if (simulatorDevicesResult.stdout.toString().contains(id)) {
      return WorkflowDevice(id: id, deviceType: DeviceType.simulator);
    }

    throw Exception('Device $id not found');
  }
}

enum DeviceType { physical, simulator }
