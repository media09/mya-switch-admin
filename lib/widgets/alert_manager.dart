import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

class AlertManagerController extends ChangeNotifier {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;
  final AudioPlayer _player = AudioPlayer();
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  StreamSubscription<void>? _playerCompleteSubscription;
  StreamSubscription<User?>? _authSubscription;
  final List<NotificationEntry> _unreadNotifications = [];
  final Set<String> _readDocuments = {};
  Timer? _stopTimer;
  bool _isPlaying = false;
  bool _disposed = false;
  bool _initialized = false;

  List<NotificationEntry> get unreadNotifications => List.unmodifiable(_unreadNotifications);
  int get unreadCount => _unreadNotifications.length;

  AlertManagerController() {
    _playerCompleteSubscription = _player.onPlayerComplete.listen((_) async {
      if (_isPlaying && !_disposed) {
        try { await _player.play(AssetSource('sounds/alert.mp3'), volume: 1.0); } catch (_) {}
      }
    });
    _authSubscription = FirebaseAuth.instance.authStateChanges().listen(_handleAuthState);
  }

  Future<void> _handleAuthState(User? user) async {
    if (_disposed) return;
    if (user == null) {
      _resetForUnauthenticatedUser();
      return;
    }
    try {
      final token = await user.getIdTokenResult(true);
      if (token.claims?['admin'] != true) {
        _resetForUnauthenticatedUser();
        return;
      }
      if (!_initialized) await _init();
    } catch (error) {
      debugPrint('Admin alert authorization failed: ' + error.toString());
      _resetForUnauthenticatedUser();
    }
  }

  void _resetForUnauthenticatedUser() {
    for (final subscription in _subscriptions) { subscription.cancel(); }
    _subscriptions.clear();
    _initialized = false;
    _unreadNotifications.clear();
    _readDocuments.clear();
    if (_isPlaying) stopAlertSound();
    if (!_disposed) notifyListeners();
  }

  Map<String, Query<Map<String, dynamic>>> _pendingQueries() => {
    'kyc_submissions': firestore.collection('kyc_submissions').where('kycstatus', isEqualTo: 'pending').limit(30),
    'mtn_payments': firestore.collection('mtn_payments').where('status', isEqualTo: 'pending').limit(30),
    'west_union': firestore.collection('west_union').where('status', isEqualTo: 'pending').limit(30),
    'withdrawals': firestore.collection('withdrawals').where('status', isEqualTo: 'pending').limit(30),
    'transactions': firestore.collection('transactions').where('status', isEqualTo: 'pending').limit(50),
  };

  Future<void> _init() async {
    final initialUser = FirebaseAuth.instance.currentUser;
    if (initialUser == null || _disposed) return;
    final initialToken = await initialUser.getIdTokenResult();
    if (initialToken.claims?['admin'] != true) return;
    await _loadReadDocuments();
    await _loadUnreadDocuments();
    final currentUser = FirebaseAuth.instance.currentUser;
    if (_disposed || currentUser == null || currentUser.uid != initialUser.uid) return;
    final currentToken = await currentUser.getIdTokenResult();
    if (currentToken.claims?['admin'] != true) return;
    _setupListeners();
    _initialized = true;
    if (_unreadNotifications.isNotEmpty) _startAlertSound();
  }

  Future<void> _loadReadDocuments() async {
    try {
      final snapshot = await firestore.collection('read_documents').orderBy('readAt', descending: true).limit(1000).get();
      for (final doc in snapshot.docs) { _readDocuments.add(doc.id); }
    } catch (error) {
      debugPrint('Unable to load notification read-state: ' + error.toString());
    }
  }

  Future<void> _loadUnreadDocuments() async {
    final queries = _pendingQueries();
    final entries = await Future.wait(queries.entries.map((entry) async {
      try {
        return MapEntry<String, QuerySnapshot<Map<String, dynamic>>?>(entry.key, await entry.value.get());
      } catch (error) {
        debugPrint('Unable to load pending ' + entry.key + ': ' + error.toString());
        return MapEntry<String, QuerySnapshot<Map<String, dynamic>>?>(entry.key, null);
      }
    }));
    for (final result in entries) {
      final resultSnapshot = result.value;
      if (resultSnapshot == null) continue;
      for (final doc in resultSnapshot.docs) {
        final data = doc.data();
        if (result.key == 'transactions' && data['transfer_type'] != 'verto') continue;
        final key = result.key + '_' + doc.id;
        if (_readDocuments.contains(key)) continue;
        if (_unreadNotifications.any((item) => item.collection == result.key && item.id == doc.id)) continue;
        _unreadNotifications.add(NotificationEntry(id: doc.id, collection: result.key, data: data));
      }
    }
    if (!_disposed) notifyListeners();
  }

  void _setupListeners() {
    for (final entry in _pendingQueries().entries) {
      final subscription = entry.value.snapshots().listen((snapshot) {
        if (_disposed) return;
        var changed = false;
        var added = false;
        for (final change in snapshot.docChanges) {
          final doc = change.doc;
          final key = entry.key + '_' + doc.id;
          final data = doc.data();
          if (data == null) continue;
          if (entry.key == 'transactions' && data['transfer_type'] != 'verto') continue;
          if (change.type == DocumentChangeType.removed || _readDocuments.contains(key)) {
            final existed = _unreadNotifications.any((item) =>
                item.collection == entry.key && item.id == doc.id);
            _unreadNotifications.removeWhere((item) =>
                item.collection == entry.key && item.id == doc.id);
            changed = existed || changed;
            continue;
          }
          final index = _unreadNotifications.indexWhere((item) =>
              item.collection == entry.key && item.id == doc.id);
          final notification = NotificationEntry(id: doc.id, collection: entry.key, data: data);
          if (index >= 0) {
            _unreadNotifications[index] = notification;
          } else {
            _unreadNotifications.add(notification);
            added = true;
          }
          changed = true;
        }
        if (changed) {
          notifyListeners();
          if (added) _startAlertSound();
          _checkAndStopAlertIfNone();
        }
      }, onError: (Object error) {
        debugPrint('Pending notification listener failed for ' + entry.key + ': ' + error.toString());
      });
      _subscriptions.add(subscription);
    }

    _subscriptions.add(firestore.collection('read_documents').orderBy('readAt', descending: true).limit(1000).snapshots().listen((snapshot) {
      if (_disposed) return;
      var changed = false;
      for (final change in snapshot.docChanges) {
        if (change.type != DocumentChangeType.added) continue;
        final key = change.doc.id;
        _readDocuments.add(key);
        final existed = _unreadNotifications.any((item) => item.collection + '_' + item.id == key);
        _unreadNotifications.removeWhere((item) => item.collection + '_' + item.id == key);
        changed = existed || changed;
      }
      if (changed) {
        notifyListeners();
        _checkAndStopAlertIfNone();
      }
    }, onError: (Object error) {
      debugPrint('Notification read-state listener failed: ' + error.toString());
    }));
  }

  Future<void> _startAlertSound() async {
    if (_disposed || _isPlaying || _unreadNotifications.isEmpty) return;
    _isPlaying = true;
    _stopTimer?.cancel();
    try {
      await _player.play(AssetSource('sounds/alert.mp3'), volume: 1.0);
    } catch (error) {
      debugPrint('Notification sound failed: ' + error.toString());
    }
    _stopTimer = Timer(const Duration(seconds: 30), stopAlertSound);
  }

  void _checkAndStopAlertIfNone() {
    if (_unreadNotifications.isEmpty && _isPlaying) stopAlertSound();
  }

  void stopAlertSound() {
    _stopTimer?.cancel();
    _isPlaying = false;
    _player.stop();
    if (!_disposed) notifyListeners();
  }

  Future<void> markAsRead(NotificationEntry entry) async {
    final key = entry.collection + '_' + entry.id;
    _unreadNotifications.removeWhere((item) =>
        item.collection == entry.collection && item.id == entry.id);
    _readDocuments.add(key);
    if (!_disposed) notifyListeners();
    _checkAndStopAlertIfNone();
    try {
      await firestore.collection('read_documents').doc(key).set({
        'collection': entry.collection,
        'docId': entry.id,
        'readAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      debugPrint('Unable to save notification read-state: ' + error.toString());
    }
  }

  void showNotificationDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => ChangeNotifierProvider.value(value: this, child: const _NotificationDialog()),
    );
  }

  @override
  void dispose() {
    _disposed = true;
    _stopTimer?.cancel();
    for (final subscription in _subscriptions) { subscription.cancel(); }
    _playerCompleteSubscription?.cancel();
    _authSubscription?.cancel();
    _player.dispose();
    super.dispose();
  }
}

class NotificationEntry {
  final String id;
  final String collection;
  final Map<String, dynamic> data;
  NotificationEntry({required this.id, required this.collection, required this.data});
}

class AlertBell extends StatelessWidget {
  const AlertBell({super.key});
  @override
  Widget build(BuildContext context) {
    final manager = Provider.of<AlertManagerController>(context);
    return GestureDetector(
      onTap: () => manager.showNotificationDialog(context),
      child: Stack(clipBehavior: Clip.none, children: [
        const Icon(Icons.notifications, size: 30),
        if (manager.unreadCount > 0) Positioned(
          right: -4, top: -4,
          child: Container(
            padding: const EdgeInsets.all(5),
            decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
            constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
            child: Text(manager.unreadCount.toString(), style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
          ),
        ),
      ]),
    );
  }
}

class _NotificationDialog extends StatelessWidget {
  const _NotificationDialog();
  @override
  Widget build(BuildContext context) {
    final manager = Provider.of<AlertManagerController>(context);
    return AlertDialog(
      title: const Text('Pending review alerts'),
      content: SizedBox(
        width: double.maxFinite, height: 320,
        child: manager.unreadNotifications.isEmpty
          ? const Center(child: Text('No pending review alerts'))
          : ListView.builder(
              itemCount: manager.unreadNotifications.length,
              itemBuilder: (context, index) {
                final entry = manager.unreadNotifications[index];
                final name = entry.data['fullName'] ?? entry.data['user_name'] ?? entry.data['sender_name'] ?? 'User';
                return Card(child: ListTile(
                  title: Text(entry.collection.replaceAll('_', ' ').toUpperCase()),
                  subtitle: Text(name.toString() + ' • ' + entry.id),
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: entry.id));
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Record ID copied')));
                  },
                  trailing: IconButton(
                    icon: const Icon(Icons.check, color: Colors.green),
                    tooltip: 'Mark as read',
                    onPressed: () async {
                      await manager.markAsRead(entry);
                      if (manager.unreadCount == 0 && context.mounted) Navigator.of(context).pop();
                    },
                  ),
                ));
              },
            ),
      ),
      actions: [
        TextButton(onPressed: () { manager.stopAlertSound(); Navigator.of(context).pop(); }, child: const Text('Stop alert')),
      ],
    );
  }
}
