enum TicketStatus {
  open, // Tiket Diterbitkan
  assigned, // Teknisi Ditugaskan
  inProgress, // Dalam Penanganan
  resolved, // Selesai
}

class ProgressStep {
  final String title;
  final String description;
  final String timestamp;
  final bool isCompleted;
  final bool isCurrent;

  const ProgressStep({
    required this.title,
    required this.description,
    required this.timestamp,
    required this.isCompleted,
    this.isCurrent = false,
  });
}

class TroubleshootingTicket {
  final String id;
  final String ticketNumber;
  final String issueTitle;
  final String symptom;
  final String createdAt;
  final TicketStatus status;
  final String technicianName;
  final String technicianPhone;
  final String area;
  final List<ProgressStep> steps;

  const TroubleshootingTicket({
    required this.id,
    required this.ticketNumber,
    required this.issueTitle,
    required this.symptom,
    required this.createdAt,
    required this.status,
    required this.technicianName,
    required this.technicianPhone,
    required this.area,
    required this.steps,
  });

  String get statusLabel {
    switch (status) {
      case TicketStatus.open:
        return 'Tiket Diterbitkan';
      case TicketStatus.assigned:
        return 'Teknisi Menuju Lokasi';
      case TicketStatus.inProgress:
        return 'Dalam Perbaikan';
      case TicketStatus.resolved:
        return 'Selesai / Pulih';
    }
  }

  static List<TroubleshootingTicket> dummyTickets() {
    return const [
      TroubleshootingTicket(
        id: 'tkt-01',
        ticketNumber: '#IN-88910',
        issueTitle: 'Gangguan Optik - Lampu LOS Merah',
        symptom: 'Lampu LOS berkedip merah dan internet mati total.',
        createdAt: 'Hari ini, 09:42 WIB',
        status: TicketStatus.assigned,
        technicianName: 'Bambang S.',
        technicianPhone: '081234567890',
        area: 'Jakarta Selatan',
        steps: [
          ProgressStep(
            title: '1. Tiket Diterbitkan (#IN-88910)',
            description: 'Keluhan dianalisis AI INDICARE. Indikasi redaman serat optik tinggi.',
            timestamp: '09:42 WIB',
            isCompleted: true,
          ),
          ProgressStep(
            title: '2. Teknisi Ditugaskan',
            description: 'Teknisi Bambang S. (Area Jaksel) siap dikerahkan ke lokasi.',
            timestamp: '09:45 WIB',
            isCompleted: true,
            isCurrent: true,
          ),
          ProgressStep(
            title: '3. Penanganan Lapangan',
            description: 'Penyambungan (splicing) kabel distribusi optik ke ODP.',
            timestamp: 'Estimasi: 45 menit',
            isCompleted: false,
          ),
          ProgressStep(
            title: '4. Selesai & Validasi Redaman',
            description: 'Sinyal pulih normal di bawah -22 dBm.',
            timestamp: '-',
            isCompleted: false,
          ),
        ],
      ),
      TroubleshootingTicket(
        id: 'tkt-02',
        ticketNumber: '#IN-87512',
        issueTitle: 'Pengecekan Wi-Fi Lambat & Rute DNS',
        symptom: 'Kecepatan internet turun drastis di jam sibuk malam.',
        createdAt: '28 Okt 2026, 20:15 WIB',
        status: TicketStatus.resolved,
        technicianName: 'Siti Rahmawati',
        technicianPhone: '081298765432',
        area: 'Jakarta Selatan',
        steps: [
          ProgressStep(
            title: '1. Tiket Diterbitkan (#IN-87512)',
            description: 'Laporan penurunan throughput Wi-Fi diterima sistem.',
            timestamp: '20:15 WIB',
            isCompleted: true,
          ),
          ProgressStep(
            title: '2. Analisis Otomatis AI',
            description: 'Optimalisasi channel 5GHz dan reset port ONT remote.',
            timestamp: '20:18 WIB',
            isCompleted: true,
          ),
          ProgressStep(
            title: '3. Validasi Kecepatan Ulang',
            description: 'Kecepatan kembali stabil 98.4 Mbps download.',
            timestamp: '20:25 WIB',
            isCompleted: true,
          ),
          ProgressStep(
            title: '4. Selesai / Tiket Ditutup',
            description: 'Pelanggan mengonfirmasi koneksi kembali normal.',
            timestamp: '20:30 WIB',
            isCompleted: true,
            isCurrent: false,
          ),
        ],
      ),
    ];
  }
}
