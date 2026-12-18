import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'profile_screen.dart';
import 'chat_troubleshooting_screen.dart';
import 'history_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  // Tab 0 = Profil (Default landing sesuai request user)
  // Tab 1 = INDICARE (Chatbot Diagnostik)
  // Tab 2 = Riwayat (History & Stepper Progres Tiket)
  int _currentIndex = 0;
  final GlobalKey<HistoryScreenState> _historyKey = GlobalKey<HistoryScreenState>();

  void _navigateToTab(int index) {
    setState(() {
      _currentIndex = index;
    });
    if (index == 2) {
      _historyKey.currentState?.loadTickets();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      // IndexedStack menjamin state dan scroll posisi ketiga tab tetap terjaga tanpa ter-reset
      body: IndexedStack(
        index: _currentIndex,
        children: [
          ProfileScreen(
            onNavigateToTroubleshoot: () => _navigateToTab(1),
          ),
          ChatTroubleshootingScreen(
            onTicketCreated: () {
              // Refresh riwayat tiket di cloud database
              _historyKey.currentState?.loadTickets();

              // Notification banner saat tiket otomatis terbit
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text(
                    'Tiket berhasil diterbitkan & tersimpan di Cloud Database!',
                  ),
                  backgroundColor: AppTheme.successContainer,
                  action: SnackBarAction(
                    label: 'LIHAT',
                    textColor: Colors.white,
                    onPressed: () => _navigateToTab(2),
                  ),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
          ),
          HistoryScreen(
            key: _historyKey,
            onNavigateToTroubleshoot: () => _navigateToTab(1),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppTheme.surfaceWhite,
          border: const Border(
            top: BorderSide(color: AppTheme.outline, width: 1),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: SafeArea(
          child: SizedBox(
            height: 64,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildNavItem(
                  index: 0,
                  label: 'Profil',
                  icon: Icons.account_circle_outlined,
                  activeIcon: Icons.account_circle_rounded,
                ),
                _buildNavItem(
                  index: 1,
                  label: 'INDICARE',
                  icon: Icons.smart_toy_outlined,
                  activeIcon: Icons.smart_toy_rounded,
                  isCenterHighlight: true,
                ),
                _buildNavItem(
                  index: 2,
                  label: 'Riwayat',
                  icon: Icons.receipt_long_outlined,
                  activeIcon: Icons.receipt_long_rounded,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required String label,
    required IconData icon,
    required IconData activeIcon,
    bool isCenterHighlight = false,
  }) {
    final isSelected = _currentIndex == index;

    return Expanded(
      child: InkWell(
        onTap: () => _navigateToTab(index),
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (isCenterHighlight) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppTheme.primary
                      : AppTheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isSelected ? activeIcon : icon,
                      size: 20,
                      color: isSelected ? Colors.white : AppTheme.textMuted,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isSelected ? Colors.white : AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              Icon(
                isSelected ? activeIcon : icon,
                size: 24,
                color: isSelected ? AppTheme.primary : AppTheme.textMuted,
              ),
              const SizedBox(height: 3),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? AppTheme.primary : AppTheme.textMuted,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
