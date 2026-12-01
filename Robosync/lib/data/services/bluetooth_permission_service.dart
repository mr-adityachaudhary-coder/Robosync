import 'dart:io';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

enum BluetoothPermissionOutcome {
  granted,
  denied,
  permanentlyDenied,
}

class BluetoothPermissionResult {
  const BluetoothPermissionResult({
    required this.outcome,
    required this.message,
  });

  final BluetoothPermissionOutcome outcome;
  final String message;

  bool get isGranted => outcome == BluetoothPermissionOutcome.granted;
}

/// Abstraction for runtime Bluetooth permissions so tests can run cleanly
/// without Android platform channels.
abstract class BluetoothPermissionGateway {
  Future<BluetoothPermissionResult> ensureBluetoothPermissions();
  Future<bool> openAppPermissionSettings();
}

/// Runtime permission handler supporting Android 12+ (BLUETOOTH_SCAN /
/// BLUETOOTH_CONNECT) and legacy Android <= 11 (location + manifest Bluetooth).
class AndroidBluetoothPermissionService implements BluetoothPermissionGateway {
  static const MethodChannel _platformChannel =
      MethodChannel('com.robosync.app/platform');

  Future<int> _getAndroidSdkInt() async {
    if (!Platform.isAndroid) return 31;
    try {
      final sdk = await _platformChannel.invokeMethod<int>('getAndroidSdkInt');
      return sdk ?? 31;
    } catch (_) {
      return 31;
    }
  }

  @override
  Future<BluetoothPermissionResult> ensureBluetoothPermissions() async {
    if (!Platform.isAndroid) {
      return const BluetoothPermissionResult(
        outcome: BluetoothPermissionOutcome.granted,
        message: 'Non-Android platform; runtime Android permissions skipped.',
      );
    }

    try {
      final sdkInt = await _getAndroidSdkInt();
      final permissionsToRequest = sdkInt >= 31
          ? <Permission>[
              Permission.bluetoothConnect,
              Permission.bluetoothScan,
            ]
          : <Permission>[
              Permission.locationWhenInUse,
            ];

      final statuses = await permissionsToRequest.request();

      final anyPermanentlyDenied = statuses.values.any(
        (status) => status.isPermanentlyDenied || status.isRestricted,
      );
      if (anyPermanentlyDenied) {
        return BluetoothPermissionResult(
          outcome: BluetoothPermissionOutcome.permanentlyDenied,
          message: sdkInt >= 31
              ? 'Bluetooth Nearby Devices permission permanently denied. Open App Settings to enable it.'
              : 'Location permission for Bluetooth Classic permanently denied. Open App Settings to enable it.',
        );
      }

      final allGranted = statuses.values.every((status) => status.isGranted);
      if (!allGranted) {
        return BluetoothPermissionResult(
          outcome: BluetoothPermissionOutcome.denied,
          message: sdkInt >= 31
              ? 'Allow "Nearby devices" (BLUETOOTH_CONNECT & BLUETOOTH_SCAN) to access paired HC-05 modules.'
              : 'Allow Location permission required by Android <= 11 to access Bluetooth Classic devices.',
        );
      }

      return BluetoothPermissionResult(
        outcome: BluetoothPermissionOutcome.granted,
        message: sdkInt >= 31
            ? 'Android 12+ Bluetooth permissions granted (API $sdkInt).'
            : 'Legacy Android Bluetooth & Location permissions granted (API $sdkInt).',
      );
    } catch (error) {
      return BluetoothPermissionResult(
        outcome: BluetoothPermissionOutcome.denied,
        message: 'Permission check failed safely: $error',
      );
    }
  }

  @override
  Future<bool> openAppPermissionSettings() async {
    try {
      return await openAppSettings();
    } catch (_) {
      return false;
    }
  }
}
