enum MessageSender { bot, user }

class DiagnosticTicket {
  final String ticketNumber;
  final String issueTitle;
  final String diagnosticSummary;
  final String technicianName;
  final String technicianPhone;
  final String area;
  final String priority;

  const DiagnosticTicket({
    required this.ticketNumber,
    required this.issueTitle,
    required this.diagnosticSummary,
    required this.technicianName,
    required this.technicianPhone,
    required this.area,
    this.priority = 'Prioritas',
  });
}

class ChatMessage {
  final String id;
  final String text;
  final MessageSender sender;
  final String timestamp;
  final DiagnosticTicket? ticket;
  final bool isRebootAction;

  const ChatMessage({
    required this.id,
    required this.text,
    required this.sender,
    required this.timestamp,
    this.ticket,
    this.isRebootAction = false,
  });
}
