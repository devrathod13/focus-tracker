import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/notification_service.dart';
import '../models/focus_flow.dart';

enum SessionState { idle, active, paused, failed, completed }

class SessionLog {
  final String id;
  final DateTime timestamp;
  final int durationSeconds;
  final bool isSuccess;
  final String flowName;
  final String customTitle;
  final String notes;

  SessionLog({
    required this.id,
    required this.timestamp,
    required this.durationSeconds,
    required this.isSuccess,
    this.flowName = 'Custom Focus',
    this.customTitle = '',
    this.notes = '',
  });
}

class FocusProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  StreamSubscription<User?>? _authSubscription;

  SessionState _sessionState = SessionState.idle;
  Timer? _timer;
  Timer? _pauseCheckTimer;
  int _elapsedSeconds = 0;
  int _pausedSeconds = 0;
  
  // Theme customization
  String _themeVibe = 'Deep Purple';
  Color _themeAccent = Colors.deepPurpleAccent;

  final Map<String, Color> themeOptions = {
    'Deep Purple': Colors.deepPurpleAccent,
    'Emerald Green': const Color(0xFF10B981),
    'Sunset Orange': const Color(0xFFF97316),
    'Electric Cyan': const Color(0xFF06B6D4),
    'Rose Pink': const Color(0xFFEC4899),
  };

  // Flows and History state
  final List<FocusFlow> _flows = [];
  FocusFlow? _activeFlow;
  final List<SessionLog> _history = [];

  // Real-time Collaboration State
  String? _activeRoomId;
  StreamSubscription<DocumentSnapshot>? _roomSubscription;
  Map<String, dynamic>? _activeRoomData;

  FocusProvider() {
    _authSubscription = _auth.authStateChanges().listen((user) {
      if (user != null) {
        loadUserData(user.uid);
      } else {
        clearUserData();
      }
    });
  }

  SessionState get sessionState => _sessionState;
  int get elapsedSeconds => _elapsedSeconds;
  List<SessionLog> get history => _history;
  List<FocusFlow> get flows => _flows;
  FocusFlow? get activeFlow => _activeFlow;
  int get pausedSeconds => _pausedSeconds;
  String get themeVibe => _themeVibe;
  Color get themeAccent => _themeAccent;

  String? get activeRoomId => _activeRoomId;
  Map<String, dynamic>? get activeRoomData => _activeRoomData;

  // Stats Calculations
  int get totalSessions => _history.length;
  int get successfulSessions => _history.where((s) => s.isSuccess).length;
  int get failedSessions => _history.where((s) => !s.isSuccess).length;

  int get totalFocusSeconds => _history
      .where((s) => s.isSuccess)
      .fold(0, (sum, item) => sum + item.durationSeconds);

  double get successRate {
    if (_history.isEmpty) return 0.0;
    return (successfulSessions / totalSessions) * 100;
  }

  void changeThemeVibe(String vibe) {
    if (themeOptions.containsKey(vibe)) {
      _themeVibe = vibe;
      _themeAccent = themeOptions[vibe]!;
      notifyListeners();
    }
  }

  // Real-time Collab Actions
  Future<void> createRoom(String roomCode, FocusFlow flow) async {
    final user = _auth.currentUser;
    if (user == null) return;

    final username = user.displayName ?? 'User';
    final roomRef = _firestore.collection('collab_rooms').doc(roomCode.toUpperCase().trim());

    final roomInfo = {
      'hostId': user.uid,
      'hostEmail': user.email,
      'flowId': flow.id,
      'flowName': flow.name,
      'durationMinutes': flow.durationMinutes,
      'allowedPauseSeconds': flow.allowedPauseSeconds,
      'restrictedApps': flow.restrictedApps,
      'members': [
        {
          'uid': user.uid,
          'username': username,
          'status': 'Ready',
        }
      ],
      'createdAt': FieldValue.serverTimestamp(),
    };

    await roomRef.set(roomInfo);
    await joinRoom(roomCode);
  }

  Future<void> joinRoom(String roomCode) async {
    final user = _auth.currentUser;
    if (user == null) return;

    final username = user.displayName ?? 'User';
    final formattedCode = roomCode.toUpperCase().trim();
    final roomRef = _firestore.collection('collab_rooms').doc(formattedCode);

    final doc = await roomRef.get();
    if (!doc.exists) {
      throw Exception("Room $formattedCode does not exist");
    }

    final List members = List.from(doc.data()?['members'] ?? []);
    final exists = members.any((m) => m['uid'] == user.uid);
    if (!exists) {
      members.add({
        'uid': user.uid,
        'username': username,
        'status': 'Ready',
      });
      await roomRef.update({'members': members});
    }

    // Bind custom Flow of the Room automatically to the joiner!
    final data = doc.data()!;
    _activeFlow = FocusFlow(
      id: data['flowId'] ?? 'collab-flow',
      name: data['flowName'] ?? 'Collab Focus',
      durationMinutes: data['durationMinutes'] ?? 30,
      allowedPauseSeconds: data['allowedPauseSeconds'] ?? 60,
      restrictedApps: List<String>.from(data['restrictedApps'] ?? []),
      creatorEmail: data['hostEmail'] ?? '',
      supervisorPhone: data['supervisorPhone'] ?? '',
    );

    _activeRoomId = formattedCode;
    _roomSubscription?.cancel();
    _roomSubscription = roomRef.snapshots().listen((snapshot) {
      if (snapshot.exists) {
        _activeRoomData = snapshot.data();
        notifyListeners();
      }
    });
    notifyListeners();
  }

  Future<void> updateMemberStatus(String status) async {
    final user = _auth.currentUser;
    if (user == null || _activeRoomId == null) return;

    final roomRef = _firestore.collection('collab_rooms').doc(_activeRoomId);
    final doc = await roomRef.get();
    if (doc.exists) {
      final List members = List.from(doc.data()?['members'] ?? []);
      for (var member in members) {
        if (member['uid'] == user.uid) {
          member['status'] = status;
        }
      }
      await roomRef.update({'members': members});
    }
  }

  Future<void> leaveRoom() async {
    final user = _auth.currentUser;
    if (user == null || _activeRoomId == null) return;

    final roomRef = _firestore.collection('collab_rooms').doc(_activeRoomId);
    final doc = await roomRef.get();
    if (doc.exists) {
      final List members = List.from(doc.data()?['members'] ?? []);
      members.removeWhere((m) => m['uid'] == user.uid);
      if (members.isEmpty) {
        await roomRef.delete();
      } else {
        await roomRef.update({'members': members});
      }
    }

    _activeRoomId = null;
    _activeRoomData = null;
    _activeFlow = null;
    _roomSubscription?.cancel();
    _roomSubscription = null;
    notifyListeners();
  }

  // Load Flows & Session history from Cloud Firestore
  Future<void> loadUserData(String uid) async {
    try {
      // 1. Fetch Custom Flows
      final flowsSnapshot = await _firestore
          .collection('flows')
          .where('userId', isEqualTo: uid)
          .get();

      _flows.clear();
      for (var doc in flowsSnapshot.docs) {
        final data = doc.data();
        _flows.add(FocusFlow(
          id: doc.id,
          name: data['name'] ?? '',
          durationMinutes: data['durationMinutes'] ?? 30,
          allowedPauseSeconds: data['allowedPauseSeconds'] ?? 60,
          restrictedApps: List<String>.from(data['restrictedApps'] ?? []),
          creatorEmail: data['creatorEmail'] ?? '',
          supervisorPhone: data['supervisorPhone'] ?? '',
        ));
      }

      // 2. Fetch Sessions history
      final sessionsSnapshot = await _firestore
          .collection('sessions')
          .where('userId', isEqualTo: uid)
          .orderBy('timestamp', descending: true)
          .get();

      _history.clear();
      for (var doc in sessionsSnapshot.docs) {
        final data = doc.data();
        final timestamp = (data['timestamp'] as Timestamp).toDate();
        _history.add(SessionLog(
          id: doc.id,
          timestamp: timestamp,
          durationSeconds: data['durationSeconds'] ?? 0,
          isSuccess: data['isSuccess'] ?? false,
          flowName: data['flowName'] ?? 'Custom Focus',
          customTitle: data['customTitle'] ?? '',
          notes: data['notes'] ?? '',
        ));
      }

      notifyListeners();
    } catch (e) {
      debugPrint("Error loading user data from Firestore: $e");
    }
  }

  // Add Flow to memory and Cloud Firestore
  Future<void> addFlow(FocusFlow flow) async {
    final user = _auth.currentUser;
    if (user == null) return;

    _flows.insert(0, flow);
    notifyListeners();

    try {
      await _firestore.collection('flows').doc(flow.id).set({
        'userId': user.uid,
        'name': flow.name,
        'durationMinutes': flow.durationMinutes,
        'allowedPauseSeconds': flow.allowedPauseSeconds,
        'restrictedApps': flow.restrictedApps,
        'creatorEmail': flow.creatorEmail,
        'supervisorPhone': flow.supervisorPhone,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint("Error saving flow to Firestore: $e");
    }
  }

  // Remove Flow from memory and Cloud Firestore
  Future<void> removeFlow(String id) async {
    _flows.removeWhere((flow) => flow.id == id);
    if (_activeFlow?.id == id) {
      _activeFlow = null;
    }
    notifyListeners();

    try {
      await _firestore.collection('flows').doc(id).delete();
    } catch (e) {
      debugPrint("Error deleting flow from Firestore: $e");
    }
  }

  // Import a shared flow by its ID (Share Code) from Cloud Firestore
  Future<void> importFlow(String flowId) async {
    final user = _auth.currentUser;
    if (user == null) return;

    final doc = await _firestore.collection('flows').doc(flowId.trim()).get();
    if (!doc.exists) {
      throw Exception("Flow not found. Please double-check the Share Code.");
    }

    final data = doc.data()!;
    final imported = FocusFlow(
      id: flowId.trim(),
      name: '${data['name'] ?? 'Imported'} 🔗',
      durationMinutes: data['durationMinutes'] ?? 30,
      allowedPauseSeconds: data['allowedPauseSeconds'] ?? 60,
      restrictedApps: List<String>.from(data['restrictedApps'] ?? []),
      creatorEmail: data['creatorEmail'] ?? 'Unknown User',
      supervisorPhone: data['supervisorPhone'] ?? '',
    );

    // Add to personal collection
    await addFlow(imported);
  }

  // Delete logged Session from memory and Cloud Firestore
  Future<void> deleteSession(String id) async {
    _history.removeWhere((session) => session.id == id);
    notifyListeners();

    try {
      await _firestore.collection('sessions').doc(id).delete();
    } catch (e) {
      debugPrint("Error deleting session from Firestore: $e");
    }
  }

  void startSession({FocusFlow? flow}) {
    _timer?.cancel();
    if (flow != null) {
      _activeFlow = flow;
    } else {
      if (_activeFlow != null && !_flows.any((f) => f.id == _activeFlow!.id)) {
        _activeFlow = null;
      }
    }
    _sessionState = SessionState.active;
    _elapsedSeconds = 0;
    _pausedSeconds = 0;
    _pauseCheckTimer?.cancel();
    
    // Sync to collab room if active
    updateMemberStatus('focusing 🔥');
    notifyListeners();

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _elapsedSeconds++;
      
      // If it's a Flow session, check if the limit duration is reached
      if (_activeFlow != null) {
        final totalDurationSeconds = _activeFlow!.durationMinutes * 60;
        if (_elapsedSeconds >= totalDurationSeconds) {
          stopSessionSafely();
          return;
        }
      }
      notifyListeners();
    });
  }

  void pauseSession() {
    _timer?.cancel();
    _sessionState = SessionState.paused;
    updateMemberStatus('paused ⏸️');
    notifyListeners();

    // Start tracking pause duration
    _pausedSeconds = 0;
    _pauseCheckTimer?.cancel();
    _pauseCheckTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _pausedSeconds++;
      updateMemberStatus('paused (${_pausedSeconds}s) ⏸️');

      if (_activeFlow != null && _activeFlow!.supervisorPhone.isNotEmpty && _pausedSeconds == 6) {
        final msg = "Hey! I just paused my strict focus session on your flow '${_activeFlow!.name}' for 6 seconds! ⏸️🔥";
        debugPrint("🔔 [WHATSAPP TRIGGERED] Sending to: ${_activeFlow!.supervisorPhone} | Msg: $msg");
        final url = Uri.parse("https://wa.me/${_activeFlow!.supervisorPhone.replaceAll(RegExp(r'\D'), '')}?text=${Uri.encodeComponent(msg)}");
        launchUrl(url, mode: LaunchMode.externalApplication).catchError((e) {
          debugPrint("❌ Error launching WhatsApp deep link: $e");
          return false;
        });
      }
      
      // If active flow exists, enforce custom pause limit
      if (_activeFlow != null && _pausedSeconds > _activeFlow!.allowedPauseSeconds) {
        timer.cancel();
        failSession(
          'system@focus.com',
          reason: 'Pause limit of ${_activeFlow!.allowedPauseSeconds}s exceeded during "${_activeFlow!.name}"',
        );
      }
      notifyListeners();
    });
  }

  void resumeSession() {
    _timer?.cancel();
    _pauseCheckTimer?.cancel();
    _sessionState = SessionState.active;
    updateMemberStatus('focusing 🔥');
    notifyListeners();

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _elapsedSeconds++;
      if (_activeFlow != null) {
        final totalDurationSeconds = _activeFlow!.durationMinutes * 60;
        if (_elapsedSeconds >= totalDurationSeconds) {
          stopSessionSafely();
          return;
        }
      }
      notifyListeners();
    });
  }

  Future<void> stopSessionSafely({String customTitle = '', String notes = ''}) async {
    _timer?.cancel();
    _pauseCheckTimer?.cancel();
    _sessionState = SessionState.completed;
    updateMemberStatus('completed ✅');
    
    final log = SessionLog(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      timestamp: DateTime.now(),
      durationSeconds: _elapsedSeconds,
      isSuccess: true,
      flowName: _activeFlow?.name ?? 'Custom Focus',
      customTitle: customTitle.isNotEmpty ? customTitle : 'Completed Session',
      notes: notes,
    );

    _history.insert(0, log);
    notifyListeners();

    final user = _auth.currentUser;
    if (user != null) {
      try {
        await _firestore.collection('sessions').doc(log.id).set({
          'userId': user.uid,
          'timestamp': Timestamp.fromDate(log.timestamp),
          'durationSeconds': log.durationSeconds,
          'isSuccess': log.isSuccess,
          'flowName': log.flowName,
          'customTitle': log.customTitle,
          'notes': log.notes,
        });
      } catch (e) {
        debugPrint("Error saving session to Firestore: $e");
      }
    }
  }

  Future<void> failSession(String userEmail, {String reason = 'Left the application', String customTitle = '', String notes = ''}) async {
    _timer?.cancel();
    _pauseCheckTimer?.cancel();
    _sessionState = SessionState.failed;
    
    if (reason.contains('Opened restricted app')) {
      final appName = reason.split('"')[1]; // Extract app name
      updateMemberStatus('opened $appName 🚨');
    } else {
      updateMemberStatus('failed ❌');
    }

    final log = SessionLog(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      timestamp: DateTime.now(),
      durationSeconds: _elapsedSeconds,
      isSuccess: false,
      flowName: _activeFlow?.name ?? 'Custom Focus',
      customTitle: customTitle.isNotEmpty ? customTitle : 'Interrupted Session',
      notes: notes.isNotEmpty ? notes : 'Violation: $reason',
    );

    _history.insert(0, log);
    notifyListeners();

    // Trigger violation alert notification
    NotificationService.sendViolationAlert(
      userEmail,
      Duration(seconds: _elapsedSeconds),
      reason: reason,
    );

    final user = _auth.currentUser;
    if (user != null) {
      try {
        await _firestore.collection('sessions').doc(log.id).set({
          'userId': user.uid,
          'timestamp': Timestamp.fromDate(log.timestamp),
          'durationSeconds': log.durationSeconds,
          'isSuccess': log.isSuccess,
          'flowName': log.flowName,
          'customTitle': log.customTitle,
          'notes': log.notes,
        });
      } catch (e) {
        debugPrint("Error saving failed session to Firestore: $e");
      }
    }
  }

  // Simulator: simulates opening a restricted app
  void simulateRestrictedAppOpen(String appName, String userEmail) {
    if (_sessionState == SessionState.active && _activeFlow != null) {
      if (_activeFlow!.restrictedApps.contains(appName)) {
        if (_activeFlow!.supervisorPhone.isNotEmpty) {
          final msg = "Hey! I just tried to open $appName during your strict focus flow '${_activeFlow!.name}'! 🚨 No cheating!";
          debugPrint("🔔 [WHATSAPP APP VIOLATION] Sending to: ${_activeFlow!.supervisorPhone} | Msg: $msg");
          final url = Uri.parse("https://wa.me/${_activeFlow!.supervisorPhone.replaceAll(RegExp(r'\D'), '')}?text=${Uri.encodeComponent(msg)}");
          launchUrl(url, mode: LaunchMode.externalApplication).catchError((e) {
            debugPrint("❌ Error launching WhatsApp app violation link: $e");
            return false;
          });
        }
        failSession(
          userEmail,
          reason: 'Opened restricted app "$appName" during "${_activeFlow!.name}"',
        );
      }
    }
  }

  void resetSession() {
    _sessionState = SessionState.idle;
    _elapsedSeconds = 0;
    _pausedSeconds = 0;
    _activeFlow = null;
    notifyListeners();
  }

  void clearUserData() {
    _flows.clear();
    _history.clear();
    _sessionState = SessionState.idle;
    _elapsedSeconds = 0;
    _pausedSeconds = 0;
    _activeFlow = null;
    _timer?.cancel();
    _pauseCheckTimer?.cancel();
    _activeRoomId = null;
    _activeRoomData = null;
    _roomSubscription?.cancel();
    _roomSubscription = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _timer?.cancel();
    _pauseCheckTimer?.cancel();
    _roomSubscription?.cancel();
    super.dispose();
  }
}
