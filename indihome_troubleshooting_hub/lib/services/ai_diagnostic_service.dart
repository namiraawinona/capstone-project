import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/troubleshooting_ticket.dart';

class DiagnosisResult {
  final String category;
  final double confidence;
  final String severity;
  final String title;
  final String actionType;
  final String message;
  final List<String> recommendedSteps;
  final Map<String, dynamic>? ticketData;
  final bool isFromLiveApi;

  DiagnosisResult({
    required this.category,
    required this.confidence,
    required this.severity,
    required this.title,
    required this.actionType,
    required this.message,
    required this.recommendedSteps,
    this.ticketData,
    this.isFromLiveApi = true,
  });

  factory DiagnosisResult.fromJson(Map<String, dynamic> json, {bool isFromLive = true}) {
    return DiagnosisResult(
      category: json['category'] ?? 'GENERAL_INQUIRY',
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.85,
      severity: json['severity'] ?? 'LOW',
      title: json['title'] ?? 'Panduan Layanan',
      actionType: json['action_type'] ?? 'FAQ_GUIDE',
      message: json['message'] ?? '',
      recommendedSteps: (json['recommended_steps'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      ticketData: json['ticket_data'],
      isFromLiveApi: isFromLive,
    );
  }
}

class AiDiagnosticService {
  // URL Server Backend Python di Cloud InstaBox
  static const String baseUrl =
      'https://8000-agq2ijadhon3ntenx63ipsrita.instabox.tech';

  // 1. Diagnosa Keluhan via Machine Learning
  static Future<DiagnosisResult> diagnose({
    required String text,
    String customerId = '1224 8891 0341',
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/api/v1/diagnose'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'text': text,
              'customer_id': customerId,
            }),
          )
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return DiagnosisResult.fromJson(data, isFromLive: true);
      }
    } catch (_) {
      // Offline fallback
    }

    return _fallbackLocalDiagnosis(text);
  }

  // 2. Ambil Riwayat Tiket dari Database Cloud
  static Future<List<TroubleshootingTicket>> fetchTickets({
    String customerId = '1224 8891 0341',
  }) async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/api/v1/tickets?customer_id=$customerId'))
          .timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        final List<dynamic> list = jsonDecode(response.body);
        return list.map((item) {
          final int step = item['current_step'] ?? 1;
          TicketStatus status = TicketStatus.open;
          if (step == 2) status = TicketStatus.assigned;
          if (step == 3) status = TicketStatus.inProgress;
          if (step >= 4) status = TicketStatus.resolved;

          final steps = [
            ProgressStep(
              title: '1. Tiket Diterbitkan (${item['ticket_number']})',
              description: 'Keluhan dianalisis AI INDICARE. Tiket perbaikan diterbitkan ke ODP.',
              timestamp: item['created_at'] ?? 'Hari ini',
              isCompleted: step >= 1,
              isCurrent: step == 1,
            ),
            ProgressStep(
              title: '2. Teknisi Ditugaskan',
              description: 'Teknisi ${item['technician_name'] ?? 'Bambang S.'} siap dikerahkan ke lokasi.',
              timestamp: 'Estimasi: ${item['eta'] ?? 'Maks. 3 Jam'}',
              isCompleted: step >= 2,
              isCurrent: step == 2,
            ),
            ProgressStep(
              title: '3. Penanganan Lapangan',
              description: 'Inspeksi redaman optik & penyambungan kabel di ODP / tiang.',
              timestamp: step >= 3 ? 'Sedang berjalan' : '-',
              isCompleted: step >= 3,
              isCurrent: step == 3,
            ),
            ProgressStep(
              title: '4. Selesai & Validasi Redaman',
              description: 'Sinyal pulih normal, redaman optik stabil di bawah -22 dBm.',
              timestamp: step >= 4 ? 'Selesai' : '-',
              isCompleted: step >= 4,
              isCurrent: step >= 4,
            ),
          ];

          return TroubleshootingTicket(
            id: item['id'].toString(),
            ticketNumber: item['ticket_number'] ?? '#IN-00000',
            issueTitle: item['title'] ?? 'Gangguan Jaringan',
            symptom: item['diagnostic_summary'] ?? 'Kendala jaringan optik',
            createdAt: item['created_at'] ?? 'Hari ini',
            status: status,
            technicianName: item['technician_name'] ?? 'Bambang S.',
            technicianPhone: item['technician_phone'] ?? '6281234567890',
            area: 'Jakarta Selatan',
            steps: steps,
          );
        }).toList();
      }
    } catch (_) {}

    return TroubleshootingTicket.dummyTickets();
  }

  // 3. Update Progress Stepper Tiket ke Database
  static Future<bool> updateTicketStep(int ticketId, int step) async {
    try {
      final response = await http.patch(
        Uri.parse('$baseUrl/api/v1/tickets/$ticketId/step'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'step': step}),
      );
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  // 4. Remote Reboot ONT ke Cloud
  static Future<bool> triggerModemReboot({String customerId = '1224 8891 0341'}) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/modem/reboot?customer_id=$customerId'),
      );
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  // 5. Bayar Tagihan (Buka Isolir) ke Cloud
  static Future<bool> payBilling({String customerId = '1224 8891 0341'}) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/billing/pay?customer_id=$customerId'),
      );
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  // 6. Ambil Profil & Perangkat dari Database
  static Future<Map<String, dynamic>?> fetchCustomerData({
    String customerId = '1224 8891 0341',
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/v1/customer/$customerId'),
      );
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
    } catch (_) {}
    return null;
  }

  // Fallback lokal jika internet offline
  static DiagnosisResult _fallbackLocalDiagnosis(String query) {
    final lower = query.toLowerCase();

    if (lower.contains('los') || lower.contains('merah') || lower.contains('optik') || lower.contains('kabel putus')) {
      return DiagnosisResult(
        category: 'OPTICAL_FAULT',
        confidence: 0.94,
        severity: 'CRITICAL',
        title: 'Gangguan Sinyal Fisik / Kabel Fiber (LOS Merah)',
        actionType: 'CREATE_TICKET',
        message:
            'Halo! Sistem mendeteksi kemungkinan redaman tinggi atau putus kabel fiber optik (Lampu LOS Merah). Tiket penanganan teknisi darurat telah disiapkan untuk Anda.',
        recommendedSteps: [
          'Pastikan kabel patchcord hitam di modem tidak terjepit.',
          'Jangan mencabut konektor optik demi keselamatan.',
          'Teknisi lapangan terdekat sedang dijadwalkan inspeksi.'
        ],
        ticketData: {
          'ticket_number': '#IN-88910',
          'title': 'Gangguan Fisik Kabel Optik (LOS Merah)',
          'category': 'Jaringan Fisik',
          'priority': 'Tinggi',
          'eta': 'Maks. 3 Jam Hari Ini'
        },
        isFromLiveApi: false,
      );
    } else if (lower.contains('lemot') || lower.contains('lambat') || lower.contains('ping') || lower.contains('buffering') || lower.contains('lelet')) {
      return DiagnosisResult(
        category: 'CONGESTION_SLOW',
        confidence: 0.88,
        severity: 'MEDIUM',
        title: 'Interferensi & Kepadatan Jalur Wi-Fi',
        actionType: 'OPTIMIZE_BAND',
        message:
            'Halo! Analisis mendeteksi kepadatan lalu lintas data atau interferensi pada frekuensi 2.4 GHz yang menyebabkan kecepatan menurun.',
        recommendedSteps: [
          'Beralih ke frekuensi 5 GHz (IndiHome-5G) untuk kecepatan maksimal.',
          'Cek daftar perangkat terhubung di menu Profil dan putuskan perangkat mencurigakan.',
          'Posisikan router di tempat terbuka.'
        ],
        isFromLiveApi: false,
      );
    } else if (lower.contains('restart') || lower.contains('reboot') || lower.contains('panas') || lower.contains('hang') || lower.contains('no internet')) {
      return DiagnosisResult(
        category: 'ROUTER_SYSTEM_HANG',
        confidence: 0.91,
        severity: 'HIGH',
        title: 'Sistem Modem Freeze / Sesi DHCP Terputus',
        actionType: 'REMOTE_REBOOT',
        message:
            'Halo! Analisis mendeteksi memory modem penuh atau sesi alokasi IP macet. Anda dapat menjalankan restart modem jarak jauh (45 detik).',
        recommendedSteps: [
          'Tekan tombol "Restart Modem" untuk reboot otomatis.',
          'Pastikan ventilasi modem tidak tertutup.',
          'Jika masih berkendala setelah restart, tiket perbaikan akan segera diterbitkan.'
        ],
        ticketData: {
          'ticket_number': '#IN-88910',
          'title': 'Perangkat ONT Hang & Sesi IP Terputus',
          'category': 'Hardware & CPE',
          'priority': 'Sedang',
          'eta': 'Remote Soft-Reboot (45s)'
        },
        isFromLiveApi: false,
      );
    } else if (lower.contains('tagihan') || lower.contains('isolir') || lower.contains('bayar') || lower.contains('lunas')) {
      return DiagnosisResult(
        category: 'BILLING_SUSPENSION',
        confidence: 0.89,
        severity: 'MEDIUM',
        title: 'Status Administrasi / Isolir Sementara',
        actionType: 'BILLING_INFO',
        message:
            'Halo! Kami mendeteksi pertanyaan seputar status tagihan atau pembatasan layanan (isolir). Tagihan Anda bulan ini tercatat Rp 385.000.',
        recommendedSteps: [
          'Periksa status tagihan pada kartu Profil Akun.',
          'Lakukan pembayaran via m-Banking atau MyIndiHome.',
          'Koneksi normal kembali 5-15 menit setelah pelunasan.'
        ],
        isFromLiveApi: false,
      );
    }

    return DiagnosisResult(
      category: 'GENERAL_INQUIRY',
      confidence: 0.75,
      severity: 'LOW',
      title: 'Panduan Mandiri Layanan IndiHome',
      actionType: 'FAQ_GUIDE',
      message:
          'Halo! Pertanyaan Anda berkaitan dengan informasi dan pengaturan mandiri modem atau layanan IndiHome.',
      recommendedSteps: [
        'Akses browser ke 192.168.1.1 untuk mengubah kata sandi Wi-Fi.',
        'Gunakan fitur Speed on Demand jika ingin upgrade kecepatan sementara.',
        'Ketik kendala spesifik jika ada masalah jaringan lain.'
      ],
      isFromLiveApi: false,
    );
  }
}
