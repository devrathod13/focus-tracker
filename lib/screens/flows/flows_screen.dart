import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart';
import '../../providers/focus_provider.dart';
import '../../models/focus_flow.dart';
import '../../services/auth_service.dart';

class FlowsScreen extends StatefulWidget {
  const FlowsScreen({super.key});

  @override
  State<FlowsScreen> createState() => _FlowsScreenState();
}

class _FlowsScreenState extends State<FlowsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _importCtrl = TextEditingController();
  bool _isImporting = false;
  String _flowName = '';
  String _supervisorPhone = '';
  double _durationMinutes = 30.0;
  double _allowedPauseSeconds = 60.0;
  final List<String> _selectedApps = [];

  final List<String> _availableApps = ['Instagram', 'Twitter', 'Facebook', 'TikTok', 'YouTube'];

  @override
  void dispose() {
    _importCtrl.dispose();
    super.dispose();
  }

  void _showCreateFlowSheet(BuildContext context) {
    _flowName = '';
    _supervisorPhone = '';
    _durationMinutes = 30.0;
    _allowedPauseSeconds = 60.0;
    _selectedApps.clear();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                top: 24,
                left: 24,
                right: 24,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.white24,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Create Custom Flow',
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                      const SizedBox(height: 20),

                      // Name Field
                      TextFormField(
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: 'Flow Name',
                          labelStyle: const TextStyle(color: Colors.white54),
                          hintText: 'e.g., Deep Work Study',
                          hintStyle: const TextStyle(color: Colors.white24),
                          filled: true,
                          fillColor: Colors.white.withOpacity(0.05),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        validator: (val) => val == null || val.isEmpty ? 'Please enter a name' : null,
                        onSaved: (val) => _flowName = val ?? '',
                      ),
                      const SizedBox(height: 20),

                      // Supervisor WhatsApp Number Field
                      TextFormField(
                        style: const TextStyle(color: Colors.white),
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          labelText: 'Supervisor WhatsApp Number (Strict reporting)',
                          labelStyle: const TextStyle(color: Colors.white54),
                          hintText: 'e.g., +15550199 or WhatsApp number',
                          hintStyle: const TextStyle(color: Colors.white24),
                          filled: true,
                          fillColor: Colors.white.withOpacity(0.05),
                          prefixIcon: const Icon(Icons.phone_iphone_rounded, color: Color(0xFF25D366), size: 20),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        onSaved: (val) => _supervisorPhone = val ?? '',
                      ),
                      const SizedBox(height: 20),

                      // Focus Duration Slider
                      Text(
                        'Focus Duration: ${_durationMinutes.round()} minutes',
                        style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold),
                      ),
                      Slider(
                        value: _durationMinutes,
                        min: 5,
                        max: 120,
                        divisions: 23,
                        activeColor: Colors.deepPurpleAccent,
                        inactiveColor: Colors.white12,
                        label: '${_durationMinutes.round()}m',
                        onChanged: (val) {
                          setModalState(() {
                            _durationMinutes = val;
                          });
                        },
                      ),
                      const SizedBox(height: 16),

                      // Allowed Pause Slider
                      Text(
                        'Allowed Pause Limit: ${_allowedPauseSeconds.round()} seconds',
                        style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold),
                      ),
                      Slider(
                        value: _allowedPauseSeconds,
                        min: 10,
                        max: 300,
                        divisions: 29,
                        activeColor: Colors.orangeAccent,
                        inactiveColor: Colors.white12,
                        label: '${_allowedPauseSeconds.round()}s',
                        onChanged: (val) {
                          setModalState(() {
                            _allowedPauseSeconds = val;
                          });
                        },
                      ),
                      const SizedBox(height: 16),

                      // Restricted Apps Chips
                      const Text(
                        'Select Restricted Apps to Monitor',
                        style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: _availableApps.map((app) {
                          final isSelected = _selectedApps.contains(app);
                          return FilterChip(
                            label: Text(app),
                            selected: isSelected,
                            selectedColor: Colors.redAccent.withOpacity(0.3),
                            checkmarkColor: Colors.redAccent,
                            labelStyle: TextStyle(
                              color: isSelected ? Colors.redAccent : Colors.white70,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            ),
                            backgroundColor: Colors.white.withOpacity(0.05),
                            onSelected: (selected) {
                              setModalState(() {
                                if (selected) {
                                  _selectedApps.add(app);
                                } else {
                                  _selectedApps.remove(app);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 32),

                      // Submit Button
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.deepPurpleAccent,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                          onPressed: () {
                            if (_formKey.currentState?.validate() ?? false) {
                              _formKey.currentState?.save();
                              
                              final auth = Provider.of<AuthService>(context, listen: false);
                              final provider = Provider.of<FocusProvider>(context, listen: false);

                              final newFlow = FocusFlow(
                                id: DateTime.now().millisecondsSinceEpoch.toString(),
                                name: _flowName,
                                durationMinutes: _durationMinutes.round(),
                                allowedPauseSeconds: _allowedPauseSeconds.round(),
                                restrictedApps: List.from(_selectedApps),
                                creatorEmail: auth.currentUser?.email ?? 'Unknown User',
                                supervisorPhone: _supervisorPhone,
                              );

                              provider.addFlow(newFlow);
                              Navigator.pop(context);

                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('"${newFlow.name}" Flow Created! Click to share or start focus.'),
                                  backgroundColor: Colors.deepPurple,
                                ),
                              );
                            }
                          },
                          child: const Text('Generate Flow & Link', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Custom Focus Flows'),
        centerTitle: true,
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.deepPurpleAccent,
        onPressed: () => _showCreateFlowSheet(context),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Consumer<FocusProvider>(
        builder: (context, provider, _) {
          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Active Focus Flows',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFF151517),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.link_rounded, color: Colors.cyanAccent, size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _importCtrl,
                          style: const TextStyle(color: Colors.white, fontSize: 13),
                          decoration: const InputDecoration(
                            hintText: 'Paste Share Code (e.g., focus://flow/...)',
                            hintStyle: TextStyle(color: Colors.white30),
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.cyan[700],
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                        ),
                        icon: _isImporting 
                            ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) 
                            : const Icon(Icons.download_rounded, size: 16),
                        label: const Text('Import', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        onPressed: _isImporting ? null : () async {
                          final code = _importCtrl.text.trim();
                          if (code.isEmpty) return;
                          
                          final cleanId = code.replaceAll('focus://flow/', '');
                          
                          setState(() => _isImporting = true);
                          try {
                            await provider.importFlow(cleanId);
                            _importCtrl.clear();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Flow successfully imported and added! 🔗🎉'),
                                backgroundColor: Colors.cyan,
                              ),
                            );
                          } catch (e) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(e.toString().replaceAll('Exception: ', '')),
                                backgroundColor: Colors.redAccent,
                              ),
                            );
                          } finally {
                            setState(() => _isImporting = false);
                          }
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Expanded(
                  child: provider.flows.isEmpty
                      ? const Center(
                          child: Text('No flows created yet.\nClick "+" to create a new one!'),
                        )
                      : ListView.builder(
                          itemCount: provider.flows.length,
                          itemBuilder: (context, index) {
                            final flow = provider.flows[index];
                            return Card(
                              margin: const EdgeInsets.only(bottom: 16),
                              color: const Color(0xFF1E1E1E),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                                side: const BorderSide(color: Colors.white10),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            flow.name,
                                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            IconButton(
                                              icon: const Icon(Icons.share, color: Colors.cyanAccent),
                                              tooltip: 'Share Flow Link',
                                              onPressed: () {
                                                Clipboard.setData(ClipboardData(text: flow.shareLink));
                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  SnackBar(
                                                    content: Text('Copied Flow Share Link: ${flow.shareLink}'),
                                                    backgroundColor: Colors.cyan,
                                                  ),
                                                );
                                              },
                                            ),
                                            IconButton(
                                              icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                                              tooltip: 'Delete Flow',
                                              onPressed: () {
                                                provider.removeFlow(flow.id);
                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  SnackBar(
                                                    content: Text('"${flow.name}" Flow Deleted'),
                                                    backgroundColor: Colors.redAccent,
                                                  ),
                                                );
                                              },
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        const Icon(Icons.timer, size: 18, color: Colors.deepPurpleAccent),
                                        const SizedBox(width: 6),
                                        Text('${flow.durationMinutes} minutes', style: const TextStyle(color: Colors.white70)),
                                        const SizedBox(width: 16),
                                        const Icon(Icons.pause_circle_outline, size: 18, color: Colors.orangeAccent),
                                        const SizedBox(width: 6),
                                        Text('Max Pause: ${flow.allowedPauseSeconds}s', style: const TextStyle(color: Colors.white70)),
                                      ],
                                    ),
                                    if (flow.restrictedApps.isNotEmpty) ...[
                                      const SizedBox(height: 12),
                                      Wrap(
                                        spacing: 6,
                                        children: flow.restrictedApps.map((app) {
                                          return Chip(
                                            label: Text(app, style: const TextStyle(fontSize: 11, color: Colors.redAccent)),
                                            backgroundColor: Colors.redAccent.withOpacity(0.05),
                                            padding: EdgeInsets.zero,
                                            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                          );
                                        }).toList(),
                                      ),
                                    ],
                                    const SizedBox(height: 16),
                                    SizedBox(
                                      width: double.infinity,
                                      child: ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.white12,
                                          foregroundColor: Colors.white,
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                        ),
                                        onPressed: () {
                                          provider.startSession(flow: flow);
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                              content: Text('Starting Flow: "${flow.name}"!'),
                                              backgroundColor: Colors.green,
                                            ),
                                          );
                                        },
                                        child: const Text('Start This Flow Session'),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
