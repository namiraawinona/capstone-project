class UserModel {
  final String id;
  final String name;
  final String customerNumber;
  final String packagePlan;
  final int speedMbps;
  final int billAmount;
  final bool isBillPaid;
  final String dueDate;
  final String wifiSSID;
  final bool isVerified;
  final String avatarUrl;

  const UserModel({
    required this.id,
    required this.name,
    required this.customerNumber,
    required this.packagePlan,
    required this.speedMbps,
    required this.billAmount,
    required this.isBillPaid,
    required this.dueDate,
    required this.wifiSSID,
    this.isVerified = true,
    required this.avatarUrl,
  });

  factory UserModel.dummy() {
    return const UserModel(
      id: 'USR-001',
      name: 'Namira Winona',
      customerNumber: '1224 8891 0341',
      packagePlan: 'IndiHome 2P (Internet + Telepon Rumah)',
      speedMbps: 100,
      billAmount: 385000,
      isBillPaid: true,
      dueDate: '20 Nov 2026',
      wifiSSID: 'IndiHome_5G_Lantai1',
      isVerified: true,
      avatarUrl:
          'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=400&auto=format&fit=crop&q=80',
    );
  }
}
