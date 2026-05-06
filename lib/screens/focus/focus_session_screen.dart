import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/focus_provider.dart';

class FocusSessionScreen extends StatefulWidget {
  const FocusSessionScreen({super.key});

  @override
  State<FocusSessionScreen> createState() => _FocusSessionScreenState();
}

class _FocusSessionScreenState extends State<FocusSessionScreen> with WidgetsBindingObserver {

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final focusProvider = Provider.of<FocusProvider>(context, listen: false);
    
    if (focusProvider.sessionState == SessionState.active) {
      if (state == AppLifecycleState.paused || 
          state == AppLifecycleState.inactive || 
          state == AppLifecycleState.detached) {
        focusProvider.pauseSession();
      }
    } else if (focusProvider.sessionState == SessionState.paused) {
      if (state == AppLifecycleState.resumed) {
        focusProvider.resumeSession();
      }
    }
  }

  String _formatDuration(int seconds) {
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<FocusProvider>(
      builder: (context, focusProvider, _) {
        final activeFlow = focusProvider.activeFlow;
        final themeAccent = focusProvider.themeAccent;

        // Calculate timer values and percentages
        int displaySeconds = 0;
        double progressPct = 1.0;

        if (focusProvider.sessionState == SessionState.active || focusProvider.sessionState == SessionState.paused) {
          if (activeFlow != null) {
            final totalSecs = activeFlow.durationMinutes * 60;
            displaySeconds = totalSecs - focusProvider.elapsedSeconds;
            if (displaySeconds < 0) displaySeconds = 0;
            progressPct = displaySeconds / totalSecs;
          } else {
            displaySeconds = focusProvider.elapsedSeconds;
            progressPct = 1.0;
          }
        } else {
          displaySeconds = 0;
          progressPct = 0.0;
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('Strict Focus Timer', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5)),
            centerTitle: true,
            elevation: 0,
            backgroundColor: Colors.transparent,
          ),
          extendBodyBehindAppBar: true,
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF0F0F10), Color(0xFF161618)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
            child: SafeArea(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Spacer(),
                    
                    // Circular Countdown Ring Stack
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        // Soft outer glowing background aura
                        Container(
                          width: 210,
                          height: 210,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: themeAccent.withOpacity(0.12),
                                blurRadius: 60,
                                spreadRadius: 15,
                              ),
                            ],
                          ),
                        ),
                        // Track Ring (uncompleted state)
                        SizedBox(
                          width: 230,
                          height: 230,
                          child: CircularProgressIndicator(
                            value: 1.0,
                            strokeWidth: 4,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white.withOpacity(0.04)),
                          ),
                        ),
                        // Active Glowing Progress Ring
                        SizedBox(
                          width: 230,
                          height: 230,
                          child: CircularProgressIndicator(
                            value: progressPct,
                            strokeWidth: 8,
                            strokeCap: StrokeCap.round,
                            valueColor: AlwaysStoppedAnimation<Color>(themeAccent),
                          ),
                        ),
                        // Timer content centered inside ring
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _formatDuration(displaySeconds),
                              style: const TextStyle(
                                fontSize: 56, 
                                fontWeight: FontWeight.bold, 
                                letterSpacing: -1.5,
                                color: Colors.white,
                              ),
                            ),
                            if (activeFlow != null) ...[
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: themeAccent.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: themeAccent.withOpacity(0.2), width: 0.5),
                                ),
                                child: Text(
                                  activeFlow.name.toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 10, 
                                    color: themeAccent, 
                                    fontWeight: FontWeight.bold, 
                                    letterSpacing: 1.2,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                    
                    const SizedBox(height: 48),
                    _buildStatusBadge(focusProvider, themeAccent),
                    
                    // Real-time Pause Threshold Tracker Card
                    if (focusProvider.sessionState == SessionState.paused && activeFlow != null) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.orange.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.orangeAccent.withOpacity(0.2)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.hourglass_bottom_rounded, size: 16, color: Colors.orangeAccent),
                            const SizedBox(width: 8),
                            Text(
                              'Pause Time: ${focusProvider.pausedSeconds}s / ${activeFlow.allowedPauseSeconds}s max',
                              style: const TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 48),
                    _buildActionButtons(focusProvider),

                    // Premium Interactive Restricted App Simulator Card
                    if (focusProvider.sessionState == SessionState.active && activeFlow != null && activeFlow.restrictedApps.isNotEmpty) ...[
                      const SizedBox(height: 40),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24.0),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFF151517),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.redAccent.withOpacity(0.15)),
                          ),
                          child: Column(
                            children: [
                              const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.warning_amber_rounded, color: Colors.redAccent, size: 16),
                                  SizedBox(width: 6),
                                  Text(
                                    'RESTRICTED APP SIMULATOR',
                                    style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 11, letterSpacing: 1.0),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                alignment: WrapAlignment.center,
                                children: activeFlow.restrictedApps.map((app) {
                                  return ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.redAccent.withOpacity(0.08),
                                      foregroundColor: Colors.redAccent,
                                      elevation: 0,
                                      side: const BorderSide(color: Colors.redAccent, width: 0.5),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                    ),
                                    icon: const Icon(Icons.open_in_new_rounded, size: 14),
                                    label: Text('Open $app', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                    onPressed: () {
                                      focusProvider.simulateRestrictedAppOpen(app, 'user@focus.com');
                                    },
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const Spacer(),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatusBadge(FocusProvider provider, Color themeAccent) {
    String text = '';
    Color color = Colors.grey;
    IconData icon = Icons.circle_outlined;

    switch (provider.sessionState) {
      case SessionState.idle:
        text = 'READY TO FOCUS';
        color = Colors.grey;
        icon = Icons.bolt_outlined;
        break;
      case SessionState.active:
        text = 'SESSION ACTIVE — DO NOT LEAVE';
        color = Colors.greenAccent;
        icon = Icons.radio_button_checked_rounded;
        break;
      case SessionState.paused:
        text = 'SESSION PAUSED';
        color = Colors.orangeAccent;
        icon = Icons.pause_circle_filled_rounded;
        break;
      case SessionState.failed:
        text = 'TERMINATED — YOU LEFT THE APP';
        color = Colors.redAccent;
        icon = Icons.cancel_outlined;
        break;
      case SessionState.completed:
        text = 'SESSION COMPLETED!';
        color = themeAccent;
        icon = Icons.stars_rounded;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.06),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.2), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 8),
          Text(
            text,
            style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.bold, letterSpacing: 0.8),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(FocusProvider provider) {
    if (provider.sessionState == SessionState.active) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ElevatedButton.icon(
            onPressed: () => provider.pauseSession(),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.amber[700],
              foregroundColor: Colors.white,
              minimumSize: const Size(140, 50),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              elevation: 4,
            ),
            icon: const Icon(Icons.pause_rounded),
            label: const Text('Pause', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 16),
          ElevatedButton.icon(
            onPressed: () => provider.stopSessionSafely(),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              minimumSize: const Size(140, 50),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              elevation: 4,
            ),
            icon: const Icon(Icons.stop_rounded),
            label: const Text('Stop', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
          ),
        ],
      );
    }

    if (provider.sessionState == SessionState.paused) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ElevatedButton.icon(
            onPressed: () => provider.resumeSession(),
            style: ElevatedButton.styleFrom(
              backgroundColor: provider.themeAccent,
              foregroundColor: Colors.white,
              minimumSize: const Size(140, 50),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              elevation: 4,
            ),
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('Resume', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 16),
          ElevatedButton.icon(
            onPressed: () => provider.stopSessionSafely(),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              minimumSize: const Size(140, 50),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              elevation: 4,
            ),
            icon: const Icon(Icons.stop_rounded),
            label: const Text('Stop', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
          ),
        ],
      );
    }

    return ElevatedButton.icon(
      onPressed: () => provider.startSession(),
      style: ElevatedButton.styleFrom(
        backgroundColor: provider.themeAccent,
        foregroundColor: Colors.white,
        minimumSize: const Size(220, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        elevation: 6,
        shadowColor: provider.themeAccent.withOpacity(0.35),
      ),
      icon: const Icon(Icons.play_arrow_rounded, size: 24),
      label: Text(
        provider.sessionState == SessionState.failed ? 'Restart Session' : 'Start Session',
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 0.5),
      ),
    );
  }
}
