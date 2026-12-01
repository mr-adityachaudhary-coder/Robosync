/// Real Android Classic Bluetooth SPP connection states for Phase 3.
enum BluetoothConnectionStatus {
  disconnected(
    badgeText: 'NOT CONNECTED',
    detail: 'Select a paired HC-05 device and tap Connect.',
  ),
  refreshing(
    badgeText: 'LOADING PAIRED...',
    detail: 'Fetching paired Bluetooth Classic devices from Android...',
  ),
  connecting(
    badgeText: 'CONNECTING...',
    detail: 'Opening RFCOMM SPP socket (00001101-0000-1000-8000-00805F9B34FB)...',
  ),
  connected(
    badgeText: 'CONNECTED',
    detail: 'Bluetooth Classic SPP link established. Motor commands disabled in Phase 3.',
  ),
  failed(
    badgeText: 'CONNECTION FAILED',
    detail: 'Could not open SPP socket. Ensure HC-05 is powered on and in range.',
  ),
  timedOut(
    badgeText: 'CONNECTION TIMEOUT',
    detail: 'HC-05 did not respond within the connection timeout window.',
  ),
  unexpectedDisconnect(
    badgeText: 'UNEXPECTED DISCONNECT',
    detail: 'Connection dropped unexpectedly. Note: Firmware may keep prior motor state.',
  ),
  bluetoothDisabled(
    badgeText: 'BLUETOOTH OFF',
    detail: 'Enable Android Bluetooth to list and connect to paired HC-05 devices.',
  ),
  permissionDenied(
    badgeText: 'PERMISSION DENIED',
    detail: 'Bluetooth permission is required to view and connect to paired devices.',
  ),
  permissionPermanentlyDenied(
    badgeText: 'PERMISSION BLOCKED',
    detail: 'Permission permanently denied. Open Android App Settings to allow Bluetooth.',
  ),
  unsupported(
    badgeText: 'UNSUPPORTED',
    detail: 'This Android device does not report Classic Bluetooth adapter support.',
  );

  const BluetoothConnectionStatus({
    required this.badgeText,
    required this.detail,
  });

  final String badgeText;
  final String detail;

  bool get isBusy =>
      this == BluetoothConnectionStatus.refreshing ||
      this == BluetoothConnectionStatus.connecting;

  bool get isConnected => this == BluetoothConnectionStatus.connected;

  bool get isError =>
      this == BluetoothConnectionStatus.failed ||
      this == BluetoothConnectionStatus.timedOut ||
      this == BluetoothConnectionStatus.unexpectedDisconnect ||
      this == BluetoothConnectionStatus.permissionPermanentlyDenied ||
      this == BluetoothConnectionStatus.unsupported;
}

/// Represents an actual paired/bonded Android Bluetooth Classic device.
class PairedBluetoothDevice {
  const PairedBluetoothDevice({
    required this.name,
    required this.address,
    this.isPaired = true,
  });

  final String name;
  final String address;
  final bool isPaired;

  String get displayName => name.trim().isEmpty ? 'Unknown Device' : name.trim();

  /// Used to sort HC-05 / HC-series / RoboSync modules to the top of the list.
  bool get isLikelyHc05 {
    final upper = displayName.toUpperCase();
    return upper.contains('HC-05') ||
        upper.contains('HC05') ||
        upper.contains('HC-') ||
        upper.contains('ROBO');
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is PairedBluetoothDevice && other.address == address);
  }

  @override
  int get hashCode => address.hashCode;
}
