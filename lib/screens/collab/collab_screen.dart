import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../providers/focus_provider.dart';
import '../../models/focus_flow.dart';

class CollabScreen extends StatefulWidget {
  const CollabScreen({super.key});

  @override
  State<CollabScreen> createState() => _CollabScreenState();
}

class _CollabScreenState extends State<CollabScreen> {
  final _joinCodeCtrl = TextEditingController();
  final _createCodeCtrl = TextEditingController();
  String? _selectedFlowId;
  bool _isJoining = false;
  bool _isCreating = false;

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<FocusProvider>(context);
    final activeRoomId = provider.activeRoomId;
    final activeRoomData = provider.activeRoomData;
    final themeAccent = provider.themeAccent;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Collaboration Rooms'),
        centerTitle: true,
      ),
      body: activeRoomId == null
          ? _buildRoomPortal(provider, themeAccent)
          : _buildActiveRoomView(provider, activeRoomId, activeRoomData, themeAccent),
    );
  }

  Widget _buildRoomPortal(FocusProvider provider, Color themeAccent) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Column(
              children: [
                Icon(Icons.groups_outlined, size: 70, color: themeAccent),
                const SizedBox(height: 16),
                const Text(
                  'Focus Together in Real-Time ⚡',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Create accountability rooms, select restricted flows, and monitor peer focus states live!',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey, fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(height: 40),

          // Join existing Room Section
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF1E1E1E),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Join Accountability Room',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _joinCodeCtrl,
                  style: const TextStyle(color: Colors.white),
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    labelText: 'Room Code (e.g., CO-DEEP)',
                    labelStyle: const TextStyle(color: Colors.white54),
                    filled: true,
                    fillColor: Colors.white.withOpacity(0.04),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: themeAccent,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: _isJoining ? null : () => _joinRoom(provider),
                    child: _isJoining
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : const Text('Join Room', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.white)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Create new Room Section
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF1E1E1E),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Create Accountability Room',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _createCodeCtrl,
                  style: const TextStyle(color: Colors.white),
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    labelText: 'New Room Code',
                    labelStyle: const TextStyle(color: Colors.white54),
                    filled: true,
                    fillColor: Colors.white.withOpacity(0.04),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 16),
                const Text('Select Room Rules & Flow:', style: TextStyle(color: Colors.white70, fontSize: 14)),
                const SizedBox(height: 8),
                provider.flows.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8.0),
                        child: Text(
                          'No flows available. Go to the Flows tab to create a custom flow first!',
                          style: TextStyle(color: Colors.redAccent, fontSize: 12),
                        ),
                      )
                    : DropdownButtonFormField<String>(
                        dropdownColor: const Color(0xFF1E1E1E),
                        value: provider.flows.any((f) => f.id == _selectedFlowId) ? _selectedFlowId : null,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: Colors.white.withOpacity(0.04),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                        ),
                        items: provider.flows.map((flow) {
                          return DropdownMenuItem<String>(
                            value: flow.id,
                            child: Text('${flow.name} (${flow.durationMinutes}m)'),
                          );
                        }).toList(),
                        onChanged: (val) => setState(() => _selectedFlowId = val),
                      ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white.withOpacity(0.08),
                      side: BorderSide(color: themeAccent, width: 1),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: _isCreating || _selectedFlowId == null ? null : () => _createRoom(provider),
                    child: _isCreating
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : Text('Create Room', style: TextStyle(color: themeAccent, fontWeight: FontWeight.bold, fontSize: 15)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveRoomView(FocusProvider provider, String roomId, Map<String, dynamic>? data, Color themeAccent) {
    if (data == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final members = List<Map<String, dynamic>>.from(data['members'] ?? []);
    final flowName = data['flowName'] ?? 'Custom Focus';
    final duration = data['durationMinutes'] ?? 30;

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Room Header Card
          Container(
            padding: const EdgeInsets.all(20),
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [themeAccent, themeAccent.withOpacity(0.35)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'ROOM: $roomId',
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    const Icon(Icons.share, color: Colors.white, size: 20),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Active Flow: $flowName ($duration mins)',
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          const Text(
            'Live Participants & Statuses',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),

          // Members List
          Expanded(
            child: ListView.builder(
              itemCount: members.length,
              itemBuilder: (context, index) {
                final member = members[index];
                final status = member['status'] ?? 'Ready';
                
                Color statusColor = Colors.grey;
                if (status.contains('focusing')) statusColor = Colors.greenAccent;
                if (status.contains('paused')) statusColor = Colors.orangeAccent;
                if (status.contains('failed') || status.contains('opened')) statusColor = Colors.redAccent;
                if (status.contains('completed')) statusColor = themeAccent;

                return Card(
                  color: const Color(0xFF1E1E1E),
                  margin: const EdgeInsets.only(bottom: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: themeAccent.withOpacity(0.12),
                      child: Text(
                        member['username']?.isNotEmpty == true ? member['username'][0].toUpperCase() : 'U',
                        style: TextStyle(color: themeAccent, fontWeight: FontWeight.bold),
                      ),
                    ),
                    title: Text(
                      member['username'] ?? 'Anonymous',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (status.contains('paused') || status.contains('failed') || status.contains('opened')) ...[
                          IconButton(
                            icon: const Icon(Icons.send_to_mobile_rounded, color: Color(0xFF25D366), size: 22),
                            tooltip: 'Nudge via WhatsApp',
                            onPressed: () async {
                              final name = member['username'] ?? 'Friend';
                              final String msg;
                              if (status.contains('opened')) {
                                final appName = status.replaceAll('opened ', '').replaceAll(' 🚨', '');
                                msg = "Hey $name! You just opened $appName during your strict focus session on Room $roomId! 🚨 No cheating, get back to work now! 🔥⚡";
                              } else if (status.contains('paused')) {
                                final durationStr = status.contains('(') ? status.substring(status.indexOf('(') + 1, status.indexOf(')')) : 'some seconds';
                                msg = "Hey $name! You have been paused for $durationStr on Collab Room $roomId! ⏸️ Get back to work right now! ⚡";
                              } else {
                                msg = "Hey $name! You failed your strict focus session on Collab Room $roomId! ❌ Get back to work right now! ⚡";
                              }
                              
                              final encodedMsg = Uri.encodeComponent(msg);
                              final url = Uri.parse("https://wa.me/?text=$encodedMsg");
                              
                              try {
                                if (await canLaunchUrl(url)) {
                                  await launchUrl(url, mode: LaunchMode.externalApplication);
                                } else {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Could not launch WhatsApp. Opening share fallback...'),
                                    ),
                                  );
                                }
                              } catch (e) {
                                debugPrint("Error launching WhatsApp link: $e");
                              }
                            },
                          ),
                          const SizedBox(width: 8),
                        ],
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: statusColor.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: statusColor.withOpacity(0.35)),
                          ),
                          child: Text(
                            status.toUpperCase(),
                            style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // Control Buttons
          const SizedBox(height: 16),
          if (provider.sessionState == SessionState.idle || provider.sessionState == SessionState.failed || provider.sessionState == SessionState.completed)
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: themeAccent,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: () {
                  provider.startSession();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Collab focus started under Room $roomId rules!'),
                      backgroundColor: themeAccent,
                    ),
                  );
                },
                child: const Text('Start Focusing Together 🔥', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white)),
              ),
            ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: TextButton(
              onPressed: () => provider.leaveRoom(),
              child: const Text('Leave Collaboration Room', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 15)),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _joinRoom(FocusProvider provider) async {
    final code = _joinCodeCtrl.text.trim();
    if (code.isEmpty) return;

    setState(() => _isJoining = true);
    try {
      await provider.joinRoom(code).timeout(const Duration(seconds: 5));
      if (mounted) {
        _joinCodeCtrl.clear();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Joined Room $code successfully!'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        String errorMsg = e.toString();
        if (e is TimeoutException) {
          errorMsg = "Connection Timeout: Please ensure Cloud Firestore API is enabled in Google Console.";
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMsg),
            backgroundColor: Colors.redAccent,
            duration: const Duration(seconds: 8),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isJoining = false);
    }
  }

  Future<void> _createRoom(FocusProvider provider) async {
    final code = _createCodeCtrl.text.trim();
    if (code.isEmpty || _selectedFlowId == null) return;

    final flow = provider.flows.firstWhere((f) => f.id == _selectedFlowId);

    setState(() => _isCreating = true);
    try {
      await provider.createRoom(code, flow).timeout(const Duration(seconds: 5));
      if (mounted) {
        _createCodeCtrl.clear();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Accountability Room $code Created!'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        String errorMsg = e.toString();
        if (e is TimeoutException) {
          errorMsg = "Connection Timeout: Please ensure Cloud Firestore API is enabled in Google Console.";
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMsg),
            backgroundColor: Colors.redAccent,
            duration: const Duration(seconds: 8),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isCreating = false);
    }
  }

  @override
  void dispose() {
    _joinCodeCtrl.dispose();
    _createCodeCtrl.dispose();
    super.dispose();
  }
}
