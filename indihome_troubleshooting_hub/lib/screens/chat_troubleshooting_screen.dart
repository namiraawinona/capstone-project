import 'dart:async';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/chat_message.dart';
import '../services/ai_diagnostic_service.dart';
import '../theme/app_theme.dart';

class ChatTroubleshootingScreen extends StatefulWidget {
  final VoidCallback onTicketCreated;

  const ChatTroubleshootingScreen({super.key, required this.onTicketCreated});

  @override
  State<ChatTroubleshootingScreen> createState() =>
      _ChatTroubleshootingScreenState();
}

class _ChatTroubleshootingScreenState extends State<ChatTroubleshootingScreen> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isRebooting = false;
  int _rebootCountdown = 45;
  Timer? _rebootTimer;

  final List<ChatMessage> _messages = [
    const ChatMessage(
      id: 'm-1',
      sender: MessageSender.bot,
      text:
          'Halo Bu Namira, ada kendala koneksi Wi-Fi? Pilih keluhan cepat di bawah atau ketik langsung kendalamu:',
      timestamp: '09:41 WIB',
    ),
  ];

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    _rebootTimer?.cancel();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _handleUserSendMessage(String text) {
    if (text.trim().isEmpty) return;

    final now = DateTime.now();
    final timeStr =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')} WIB';

    setState(() {
      _messages.add(
        ChatMessage(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          text: text,
          sender: MessageSender.user,
          timestamp: timeStr,
        ),
      );
    });
    _textController.clear();
    _scrollToBottom();

    // AI Machine Learning Diagnostic Engine
    _runAiDiagnosis(text);
  }

  Future<void> _runAiDiagnosis(String userQuery) async {
    final now = DateTime.now();
    final timeStr =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')} WIB';

    // Panggil Machine Learning / NLP Diagnostic Service
    final result = await AiDiagnosticService.diagnose(text: userQuery);
    if (!mounted) return;

    if (result.actionType == 'REMOTE_REBOOT') {
      _startRemoteReboot();
      return;
    }

    final confidencePercent = (result.confidence * 100).toStringAsFixed(1);
    final buffer = StringBuffer();
    buffer.writeln(result.message);
    buffer.writeln();
    buffer.writeln('🎯 Diagnosis AI: ${result.title}');
    buffer.writeln(
        '📊 Akurasi Model: $confidencePercent%${result.isFromLiveApi ? " (Live ML Engine)" : ""}');

    if (result.recommendedSteps.isNotEmpty) {
      buffer.writeln('\n💡 Saran Solusi:');
      for (int i = 0; i < result.recommendedSteps.length; i++) {
        buffer.writeln('${i + 1}. ${result.recommendedSteps[i]}');
      }
    }

    DiagnosticTicket? ticket;
    if (result.actionType == 'CREATE_TICKET') {
      final tData = result.ticketData;
      ticket = DiagnosticTicket(
        ticketNumber: tData?['ticket_number'] ?? '#IN-88910',
        issueTitle: tData?['title'] ?? 'Gangguan Fisik Kabel Optik (LOS Merah)',
        diagnosticSummary: tData?['diagnostic_summary'] ??
            'Redaman optik mencapai -32.5 dBm. Terdeteksi via INDICARE NLP Engine.',
        technicianName: tData?['technician_name'] ?? 'Bambang S.',
        technicianPhone: tData?['technician_phone'] ?? '6281234567890',
        area: 'Jakarta Selatan',
      );
      widget.onTicketCreated();
    }

    setState(() {
      _messages.add(
        ChatMessage(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          text: buffer.toString().trim(),
          sender: MessageSender.bot,
          timestamp: timeStr,
          ticket: ticket,
        ),
      );
    });
    _scrollToBottom();
  }

  void _startRemoteReboot() {
    final now = DateTime.now();
    final timeStr =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')} WIB';

    setState(() {
      _isRebooting = true;
      _rebootCountdown = 45;
      _messages.add(
        ChatMessage(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          text:
              'Memulai perintah restart modem jarak jauh via protokol TR-069. Modem sedang reboot, mohon tunggu...',
          sender: MessageSender.bot,
          timestamp: timeStr,
          isRebootAction: true,
        ),
      );
    });
    _scrollToBottom();

    _rebootTimer?.cancel();
    _rebootTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        if (_rebootCountdown > 1) {
          _rebootCountdown--;
        } else {
          _isRebooting = false;
          timer.cancel();
          _messages.add(
            ChatMessage(
              id: DateTime.now().millisecondsSinceEpoch.toString(),
              text:
                  '✅ Modem berhasil di-restart! Koneksi optik dan Wi-Fi telah kembali normal (Status: Optimal).',
              sender: MessageSender.bot,
              timestamp:
                  '${DateTime.now().hour.toString().padLeft(2, '0')}:${DateTime.now().minute.toString().padLeft(2, '0')} WIB',
            ),
          );
          _scrollToBottom();
        }
      });
    });
  }

  Future<void> _launchWhatsApp(String phone, String ticketNo) async {
    final message = Uri.encodeComponent(
      'Halo Teknisi Siaga IndiHome,\nSaya pelanggan an. Namira Winona (ID: 122488910341).\nMengalami kendala: Lampu LOS Merah.\nNo. Tiket Aplikasi: $ticketNo.\nMohon bantuannya, terima kasih.',
    );
    final url = 'https://wa.me/$phone?text=$message';
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tidak dapat membuka WhatsApp')),
        );
      }
    }
  }

  Future<void> _callEmergency147() async {
    final uri = Uri.parse('tel:147');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        titleSpacing: 16,
        leadingWidth: 48,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16),
          child: Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                'assets/logo_indicare.png',
                width: 32,
                height: 32,
                fit: BoxFit.cover,
              ),
            ),
          ),
        ),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'INDICARE',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary,
                  ),
                ),
                SizedBox(width: 6),
                Icon(Icons.verified_user_rounded,
                    color: AppTheme.success, size: 14),
              ],
            ),
            Text(
              'Asisten AI Diagnostik 24/7',
              style: TextStyle(
                fontSize: 11,
                color: AppTheme.textMuted,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.support_agent_rounded,
                color: AppTheme.primary),
            tooltip: 'Call Center 188',
            onPressed: () => launchUrl(Uri.parse('tel:188')),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          // Banner Status 24/7
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: AppTheme.surfaceContainerLow,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppTheme.success,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'AI Siaga Aktif • Respon Instan',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
                const Text(
                  'Bebas Pulsa 188',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primary,
                  ),
                ),
              ],
            ),
          ),

          // Messages View
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                final isBot = msg.sender == MessageSender.bot;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Column(
                    crossAxisAlignment: isBot
                        ? CrossAxisAlignment.start
                        : CrossAxisAlignment.end,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: isBot
                            ? MainAxisAlignment.start
                            : MainAxisAlignment.end,
                        children: [
                          if (isBot) ...[
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.asset(
                                'assets/logo_indicare.png',
                                width: 30,
                                height: 30,
                                fit: BoxFit.cover,
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: isBot
                                    ? AppTheme.surfaceWhite
                                    : AppTheme.primary,
                                borderRadius: BorderRadius.only(
                                  topLeft: const Radius.circular(16),
                                  topRight: const Radius.circular(16),
                                  bottomLeft: Radius.circular(isBot ? 4 : 16),
                                  bottomRight: Radius.circular(isBot ? 16 : 4),
                                ),
                                border: isBot
                                    ? Border.all(color: AppTheme.outline)
                                    : null,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.02),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Text(
                                msg.text,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  height: 1.4,
                                  color: isBot
                                      ? AppTheme.textPrimary
                                      : Colors.white,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                          if (!isBot) ...[
                            const SizedBox(width: 8),
                            CircleAvatar(
                              radius: 15,
                              backgroundColor: AppTheme.surfaceContainerHigh,
                              child: const Icon(Icons.person_rounded,
                                  size: 16, color: AppTheme.textPrimary),
                            ),
                          ],
                        ],
                      ),

                      // Remote Reboot Progress Box (if active)
                      if (msg.isRebootAction && _isRebooting) ...[
                        const SizedBox(height: 10),
                        Padding(
                          padding: const EdgeInsets.only(left: 38),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppTheme.warningSoft,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                  color: AppTheme.warning.withValues(alpha: 0.3)),
                            ),
                            child: Row(
                              children: [
                                const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 3,
                                    color: AppTheme.warning,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Me-restart Modem...',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.textPrimary,
                                        ),
                                      ),
                                      Text(
                                        'Tersisa $_rebootCountdown detik lagi hingga selesai.',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppTheme.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],

                      // Diagnostic Ticket Card (If present in message)
                      if (msg.ticket != null) ...[
                        const SizedBox(height: 10),
                        Padding(
                          padding: const EdgeInsets.only(left: 38),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceWhite,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                  color: AppTheme.error.withValues(alpha: 0.3)),
                              boxShadow: [
                                BoxShadow(
                                  color: AppTheme.error.withValues(alpha: 0.05),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(
                                            Icons.home_repair_service_rounded,
                                            color: AppTheme.primary,
                                            size: 18),
                                        const SizedBox(width: 6),
                                        Text(
                                          'Tiket: ${msg.ticket!.ticketNumber}',
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w800,
                                            color: AppTheme.primary,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: AppTheme.errorSoft,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        msg.ticket!.priority,
                                        style: const TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          color: AppTheme.error,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  msg.ticket!.issueTitle,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  msg.ticket!.diagnosticSummary,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppTheme.textMuted,
                                    height: 1.3,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                const Divider(
                                    color: AppTheme.outline, height: 1),
                                const SizedBox(height: 10),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'Teknisi Siaga:',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: AppTheme.textMuted,
                                      ),
                                    ),
                                    Text(
                                      '${msg.ticket!.technicianName} (${msg.ticket!.area})',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: ElevatedButton.icon(
                                        onPressed: () => _launchWhatsApp(
                                          msg.ticket!.technicianPhone,
                                          msg.ticket!.ticketNumber,
                                        ),
                                        icon: const Icon(Icons.chat_rounded,
                                            size: 16),
                                        label: const Text('Chat WhatsApp'),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor:
                                              AppTheme.successContainer,
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(
                                              vertical: 10),
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          minimumSize: Size.zero,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    OutlinedButton.icon(
                                      onPressed: _callEmergency147,
                                      icon: const Icon(Icons.call_rounded,
                                          size: 15,
                                          color: AppTheme.textPrimary),
                                      label: const Text('147',
                                          style: TextStyle(
                                              color: AppTheme.textPrimary)),
                                      style: OutlinedButton.styleFrom(
                                        side: const BorderSide(
                                            color: AppTheme.outline),
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12, vertical: 10),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        minimumSize: Size.zero,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],

                      // Message Timestamp
                      Padding(
                        padding: const EdgeInsets.only(top: 4, left: 38, right: 38),
                        child: Text(
                          msg.timestamp,
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppTheme.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),

          // Quick Action Pills
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.surfaceWhite,
              border: const Border(top: BorderSide(color: AppTheme.outline)),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildQuickPill(
                    icon: Icons.error_outline_rounded,
                    iconColor: AppTheme.error,
                    label: '🔴 Lampu LOS Merah',
                    onTap: () => _handleUserSendMessage('Lampu LOS di modem berkedip merah dan internet mati total.'),
                  ),
                  const SizedBox(width: 8),
                  _buildQuickPill(
                    icon: Icons.speed_rounded,
                    iconColor: AppTheme.warning,
                    label: 'Wi-Fi Lambat',
                    onTap: () => _handleUserSendMessage('Koneksi Wi-Fi sangat lambat dan buffering saat nonton.'),
                  ),
                  const SizedBox(width: 8),
                  _buildQuickPill(
                    icon: Icons.wifi_off_rounded,
                    iconColor: AppTheme.textMuted,
                    label: 'Tidak Ada Internet',
                    onTap: () => _handleUserSendMessage('Status Wi-Fi terhubung tapi tidak ada akses internet.'),
                  ),
                  const SizedBox(width: 8),
                  _buildQuickPill(
                    icon: Icons.restart_alt_rounded,
                    iconColor: AppTheme.primary,
                    label: 'Restart Modem',
                    onTap: () => _handleUserSendMessage('Tolong restart modem saya dari jauh.'),
                  ),
                ],
              ),
            ),
          ),

          // Bottom Input Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            color: AppTheme.surfaceWhite,
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.camera_alt_outlined,
                      color: AppTheme.textMuted),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Fitur foto modem disimulasikan.'),
                        duration: Duration(seconds: 1),
                      ),
                    );
                  },
                ),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: TextField(
                      controller: _textController,
                      style: const TextStyle(fontSize: 13.5),
                      decoration: const InputDecoration(
                        hintText: 'Ketik pesan atau keluhan Wi-Fi...',
                        border: InputBorder.none,
                        hintStyle: TextStyle(fontSize: 13, color: AppTheme.textMuted),
                      ),
                      onSubmitted: _handleUserSendMessage,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  decoration: const BoxDecoration(
                    color: AppTheme.primary,
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.send_rounded,
                        color: Colors.white, size: 18),
                    onPressed: () => _handleUserSendMessage(_textController.text),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickPill({
    required IconData icon,
    required Color iconColor,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: AppTheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.outline),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: iconColor, size: 14),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
