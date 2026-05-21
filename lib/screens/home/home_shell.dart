import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../blocs/connection/connection_bloc.dart';
import '../../blocs/connection/connection_state.dart';
import '../../core/theme/app_theme.dart';
import '../chat/chat_screen.dart';
import '../connection/connection_screen.dart';
import '../image_transfer/image_transfer_screen.dart';
import '../audio_transfer/audio_transfer_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _currentIndex = 0;

  final List<Widget> _screens = const [
    _ConnectionTab(),
    ChatScreen(),
    ImageTransferScreen(),
    AudioTransferScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return BlocListener<ConnectionBloc, ConnectionBlocState>(
      listener: (context, state) {
        // Auto-navigate to chat when connected
        if (state.isConnected && _currentIndex == 0) {
          setState(() => _currentIndex = 1);
        }
        // Return to connection screen when disconnected
        if (!state.isConnected &&
            !state.isConnecting &&
            _currentIndex != 0) {
          // Show snackbar but don't force navigation
        }
      },
      child: Scaffold(
        body: IndexedStack(
          index: _currentIndex,
          children: _screens,
        ),
        bottomNavigationBar: _buildBottomNav(),
      ),
    );
  }

  Widget _buildBottomNav() {
    return BlocBuilder<ConnectionBloc, ConnectionBlocState>(
      builder: (context, state) {
        return Container(
          decoration: BoxDecoration(
            color: AppTheme.surfaceDark,
            border: Border(
              top: BorderSide(color: Colors.white.withOpacity(0.06)),
            ),
          ),
          child: NavigationBar(
            backgroundColor: Colors.transparent,
            indicatorColor: AppTheme.primaryColor.withOpacity(0.15),
            selectedIndex: _currentIndex,
            onDestinationSelected: (index) {
              // Prevent navigating to non-connection tabs when disconnected
              if (index != 0 && !state.isConnected) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Connect to a device first'),
                    backgroundColor: AppTheme.warningColor,
                  ),
                );
                return;
              }
              setState(() => _currentIndex = index);
            },
            destinations: [
              NavigationDestination(
                icon: Icon(
                  Icons.usb,
                  color: _currentIndex == 0
                      ? AppTheme.primaryColor
                      : AppTheme.textSecondary,
                ),
                label: 'Connect',
              ),
              NavigationDestination(
                icon: Stack(
                  children: [
                    Icon(
                      Icons.chat_bubble_outline,
                      color: _currentIndex == 1
                          ? AppTheme.primaryColor
                          : AppTheme.textSecondary,
                    ),
                    if (!state.isConnected)
                      Positioned(
                        right: 0,
                        top: 0,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppTheme.textSecondary,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
                label: 'Chat',
              ),
              NavigationDestination(
                icon: Icon(
                  Icons.image_outlined,
                  color: _currentIndex == 2
                      ? AppTheme.primaryColor
                      : AppTheme.textSecondary,
                ),
                label: 'Images',
              ),
              NavigationDestination(
                icon: Icon(
                  Icons.mic_none,
                  color: _currentIndex == 3
                      ? AppTheme.primaryColor
                      : AppTheme.textSecondary,
                ),
                label: 'Audio',
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Wrapper that passes the onConnected callback to ConnectionScreen
class _ConnectionTab extends StatelessWidget {
  const _ConnectionTab();

  @override
  Widget build(BuildContext context) {
    return ConnectionScreen(
      onConnected: () {
        // Navigation is handled by HomeShell's BlocListener
      },
    );
  }
}
