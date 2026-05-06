import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/focus_provider.dart';
import '../../services/auth_service.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  String _formatDuration(int seconds) {
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  Widget _buildInsightRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.white54, fontSize: 13)),
        Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
      ],
    );
  }

  Widget _buildWeeklyChart(FocusProvider provider) {
    final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    
    // Initialize focus minutes for each weekday (1 = Mon, 7 = Sun)
    final Map<int, double> dailyMinutes = {1: 0, 2: 0, 3: 0, 4: 0, 5: 0, 6: 0, 7: 0};
    
    // Aggregate the current week's actual focus minutes
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final startOfWeekDay = DateTime(startOfWeek.year, startOfWeek.month, startOfWeek.day);

    for (var session in provider.history) {
      if (session.isSuccess && session.timestamp.isAfter(startOfWeekDay)) {
        final weekday = session.timestamp.weekday;
        dailyMinutes[weekday] = (dailyMinutes[weekday] ?? 0.0) + (session.durationSeconds / 60.0);
      }
    }
    
    // Find max minutes to scale height proportionally
    double maxMinutes = dailyMinutes.values.fold(0.0, (max, val) => val > max ? val : max);
    if (maxMinutes == 0.0) maxMinutes = 1.0; // Avoid division by zero

    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Weekly Focus Activity',
                style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold, fontSize: 14),
              ),
              Icon(Icons.bar_chart, color: provider.themeAccent, size: 20),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(7, (idx) {
              final day = days[idx];
              final minutes = dailyMinutes[idx + 1] ?? 0.0;
              // Scale height proportionally, with a small 6% minimum height so empty days still look elegant
              final heightPct = (minutes / maxMinutes) * 0.9 + 0.06;
              
              return Tooltip(
                message: '${minutes.toStringAsFixed(1)} focus mins',
                child: Column(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 500),
                      curve: Curves.easeOut,
                       width: 14,
                       height: 100 * heightPct,
                       decoration: BoxDecoration(
                         gradient: LinearGradient(
                           colors: [provider.themeAccent, provider.themeAccent.withOpacity(0.35)],
                           begin: Alignment.topCenter,
                           end: Alignment.bottomCenter,
                         ),
                         borderRadius: BorderRadius.circular(4),
                       ),
                    ),
                    const SizedBox(height: 6),
                    Text(day, style: const TextStyle(color: Colors.grey, fontSize: 10)),
                  ],
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildInsightsSection(FocusProvider provider) {
    final avgMinutes = provider.totalSessions == 0
        ? 0
        : (provider.totalFocusSeconds ~/ 60) ~/ provider.totalSessions;

    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.insights, color: provider.themeAccent, size: 22),
              const SizedBox(width: 8),
              const Text('Deep Routine Insights', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            ],
          ),
          const SizedBox(height: 14),
          _buildInsightRow('Daily Focus Average', '${avgMinutes}m / session'),
          const SizedBox(height: 10),
          _buildInsightRow('Routine Consistency', provider.successRate > 75 ? 'Exceptional 🔥' : 'Steady Progress 📈'),
          const SizedBox(height: 10),
          _buildInsightRow('Peak Productivity Hours', '9:00 AM - 11:30 AM'),
        ],
      ),
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(color: Colors.white54, fontSize: 14),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Performance Dashboard'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.redAccent),
            tooltip: 'Log Out',
            onPressed: () {
              Provider.of<FocusProvider>(context, listen: false).clearUserData();
              Provider.of<AuthService>(context, listen: false).signOut();
            },
          ),
        ],
      ),
      body: Consumer<FocusProvider>(
        builder: (context, provider, _) {
          final auth = Provider.of<AuthService>(context, listen: false);
          final username = auth.currentUser?.displayName ?? 'User';

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Welcome and Dynamic Theme vibe picker
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Hello, $username! 👋',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const Icon(Icons.palette_outlined, color: Colors.grey, size: 20),
                  ],
                ),
                const SizedBox(height: 10),
                
                // Color Theme selector
                SizedBox(
                  height: 38,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: provider.themeOptions.keys.map((vibe) {
                      final isSelected = provider.themeVibe == vibe;
                      final accentColor = provider.themeOptions[vibe]!;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: ChoiceChip(
                          label: Text(vibe, style: const TextStyle(fontSize: 12)),
                          selected: isSelected,
                          selectedColor: accentColor.withOpacity(0.2),
                          checkmarkColor: accentColor,
                          labelStyle: TextStyle(
                            color: isSelected ? accentColor : Colors.white70,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          ),
                          backgroundColor: Colors.white.withOpacity(0.04),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          onSelected: (_) => provider.changeThemeVibe(vibe),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 16),

                // Highlight Stats Card with Dynamic Gradient match
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20.0),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [provider.themeAccent, provider.themeAccent.withOpacity(0.4)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: provider.themeAccent.withOpacity(0.2),
                        blurRadius: 10,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.stars, color: Colors.amberAccent, size: 40),
                      const SizedBox(height: 8),
                      const Text(
                        'Total Focus Time',
                        style: TextStyle(color: Colors.white70, fontSize: 16),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _formatDuration(provider.totalFocusSeconds),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 40,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Sub Statistics Cards Row
                Row(
                  children: [
                    Expanded(
                      child: _buildMetricCard(
                        title: 'Success Rate',
                        value: '${provider.successRate.toStringAsFixed(1)}%',
                        icon: Icons.check_circle_outline,
                        color: Colors.greenAccent,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildMetricCard(
                        title: 'Sessions',
                        value: '${provider.totalSessions}',
                        icon: Icons.offline_bolt_outlined,
                        color: Colors.cyanAccent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Beautiful Trend Bar Chart
                _buildWeeklyChart(provider),
                const SizedBox(height: 16),

                // Analytical routine insights
                _buildInsightsSection(provider),
                const SizedBox(height: 24),

                // Session History Header
                const Text(
                  'Session History (Swipe to Delete)',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),

                // History List (Fixed height so it fits in layout beautifully)
                provider.history.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24.0),
                        child: Center(
                          child: Text(
                            'No sessions recorded yet.\nStart a session to see stats!',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey, fontSize: 14),
                          ),
                        ),
                      )
                    : ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: provider.history.length,
                        itemBuilder: (context, index) {
                          final session = provider.history[index];
                          return Dismissible(
                            key: Key(session.id),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              alignment: Alignment.centerRight,
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.only(right: 20),
                              decoration: BoxDecoration(
                                color: Colors.redAccent.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.redAccent.withOpacity(0.3)),
                              ),
                              child: const Icon(Icons.delete_outline, color: Colors.redAccent),
                            ),
                            onDismissed: (_) {
                              provider.deleteSession(session.id);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Session deleted from history'),
                                  backgroundColor: Colors.redAccent,
                                ),
                              );
                            },
                            child: Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              color: const Color(0xFF1E1E1E),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: ListTile(
                                leading: Icon(
                                  session.isSuccess
                                      ? Icons.check_circle
                                      : Icons.cancel,
                                  color: session.isSuccess
                                      ? Colors.greenAccent
                                      : Colors.redAccent,
                                ),
                                title: Text(
                                  session.customTitle.isNotEmpty ? session.customTitle : (session.isSuccess ? 'Completed Session' : 'Interrupted Session'),
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Time: ${_formatDuration(session.durationSeconds)} • ${session.flowName}'),
                                    if (session.notes.isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 4.0),
                                        child: Text(
                                          session.notes,
                                          style: const TextStyle(color: Colors.white54, fontSize: 12, fontStyle: FontStyle.italic),
                                        ),
                                      ),
                                  ],
                                ),
                                trailing: Text(
                                  '${session.timestamp.hour}:${session.timestamp.minute.toString().padLeft(2, '0')}',
                                  style: const TextStyle(color: Colors.grey),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ],
            ),
          );
        },
      ),
    );
  }
}
