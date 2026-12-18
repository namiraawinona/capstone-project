enum DeviceType { phone, laptop, tv, tablet, other }

class ConnectedDevice {
  final String id;
  final String name;
  final String ipAddress;
  final String connectionType; // e.g. "Wi-Fi 5GHz" or "LAN Kabel"
  final DeviceType type;
  final bool isOnline;

  const ConnectedDevice({
    required this.id,
    required this.name,
    required this.ipAddress,
    required this.connectionType,
    required this.type,
    this.isOnline = true,
  });

  static List<ConnectedDevice> dummyDevices() {
    return const [
      ConnectedDevice(
        id: 'dev-1',
        name: 'iPhone 15 Pro - Namira',
        ipAddress: '192.168.1.101',
        connectionType: 'Wi-Fi 5GHz',
        type: DeviceType.phone,
      ),
      ConnectedDevice(
        id: 'dev-2',
        name: 'MacBook Air M2 - Work',
        ipAddress: '192.168.1.102',
        connectionType: 'Wi-Fi 5GHz',
        type: DeviceType.laptop,
      ),
      ConnectedDevice(
        id: 'dev-3',
        name: 'Samsung Smart TV 55"',
        ipAddress: '192.168.1.103',
        connectionType: 'LAN Kabel',
        type: DeviceType.tv,
      ),
      ConnectedDevice(
        id: 'dev-4',
        name: 'iPad Pro 11 - Studio',
        ipAddress: '192.168.1.104',
        connectionType: 'Wi-Fi 5GHz',
        type: DeviceType.tablet,
      ),
      ConnectedDevice(
        id: 'dev-5',
        name: 'Xiaomi Robot Vacuum',
        ipAddress: '192.168.1.105',
        connectionType: 'Wi-Fi 2.4GHz',
        type: DeviceType.other,
      ),
      ConnectedDevice(
        id: 'dev-6',
        name: 'PlayStation 5 Console',
        ipAddress: '192.168.1.106',
        connectionType: 'LAN Kabel',
        type: DeviceType.other,
      ),
    ];
  }
}
