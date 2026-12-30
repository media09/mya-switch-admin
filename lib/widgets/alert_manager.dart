import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart';


class AlertManagerController extends ChangeNotifier {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;
  final AudioPlayer _player = AudioPlayer();

  bool _isPlaying = false;
  Timer? _stopTimer;

  final List<NotificationEntry> _unreadNotifications = [];
  List<NotificationEntry> get unreadNotifications => List.unmodifiable(_unreadNotifications);
  int get unreadCount => _unreadNotifications.length;

  final Set<String> _readDocuments = {};

  AlertManagerController() {
    _init();

    // Attach the player complete listener only once here: Icons.delete
    _player.onPlayerComplete.listen((event) async {
      if (_isPlaying) {
        print('[AlertManager] 🔁 Replaying alert sound...');
        await _player.play(AssetSource('sounds/alert.mp3'), volume: 1.0);
      } else {
        print('[AlertManager] Player complete but _isPlaying is false - no replay');
      }
    });
  }

  Future<void> _init() async {
    print('[AlertManager] Initializing...');
    await _loadReadDocuments();
    await _loadUnreadDocuments();
    _setupListeners();

    if (_unreadNotifications.isNotEmpty) {
      _startAlertSound();
    }
  }

  Future<void> _loadReadDocuments() async {
    print('[AlertManager] Fetching read_documents...');
    final snapshot = await firestore.collection('read_documents').get();
    for (final doc in snapshot.docs) {
      _readDocuments.add(doc.id);
      print('[AlertManager] READ_DOC_LOADED: ${doc.id}');
    }
    print('[AlertManager] DONE loading ${_readDocuments.length} read keys.');
  }

  void _checkAndStopAlertIfNone() {
    if (_unreadNotifications.isEmpty && _isPlaying) {
      print('[AlertManager] No unread notifications left — stopping alert sound.');
      stopAlertSound();
    }
  }

  Future<void> _loadUnreadDocuments() async {
    final collections = [
      'kyc_submissions',
      'mtn_payments',
      'momo',
      'om',
      'camtel',
      'fund_transactions',
      'west_union',
      'withdrawals',
      'buy_unit',
      'transactions',
    ];

    for (final col in collections) {
      final snapshot = await firestore.collection(col).get();
      for (final doc in snapshot.docs) {
        final key = '${col}_${doc.id}';

        if (!_readDocuments.contains(key)) {
          final exists = _unreadNotifications.any((e) => e.id == doc.id && e.collection == col);
          if (!exists) {
            final data = doc.data();
            // ignore: unnecessary_null_comparison
            if (data == null) {
              print('[AlertManager] WARNING: Document data null for $key; skipping');
              continue;
            }

            _unreadNotifications.add(NotificationEntry(id: doc.id, collection: col, data: data));
            print('[AlertManager] UNREAD_LOADED: $key');
          } else {
            print('[AlertManager] DUPLICATE_IGNORED: $key during load');
          }
        } else {
          print('[AlertManager] SKIP_ALREADY_READ: $key during load');
        }
      }
    }
    notifyListeners();
  }

  void _setupListeners() {
    final collections = [
      'kyc_submissions',
      'mtn_payments',
      'momo',
      'om',
      'camtel',
      'fund_transactions',
      'west_union',
      'withdrawals',
      'buy_unit',
      'transactions',
    ];

    for (final col in collections) {
      firestore.collection(col).snapshots().listen((snapshot) {
        print('[AlertManager] Listening live changes in: $col with ${snapshot.docChanges.length} changes');

        for (final change in snapshot.docChanges) {
          print('[AlertManager] CHANGE: $col/${change.doc.id} TYPE: ${change.type}');

          if (change.type == DocumentChangeType.added) {
            final doc = change.doc;
            final key = '${col}_${doc.id}';

            if (_readDocuments.contains(key)) {
              print('[AlertManager] NEW_DOC_IGNORED_ALREADY_READ: $key');
              continue;
            }

            final exists = _unreadNotifications.any((e) => e.id == doc.id && e.collection == col);
            if (!exists) {
              final data = doc.data();
              if (data == null) {
                print('[AlertManager] WARNING: Document data is null for $key; skipping');
                continue;
              }

              print('[AlertManager] NEW_DOC_ALERT: $key');

              _unreadNotifications.add(NotificationEntry(id: doc.id, collection: col, data: data));
              notifyListeners();
              _startAlertSound();
            } else {
              print('[AlertManager] NEW_DOC_DUPLICATE_IGNORED: $key');
            }
          }
        }
      });
    }

    firestore.collection('read_documents').snapshots().listen((snapshot) {
      for (final change in snapshot.docChanges) {
        final key = change.doc.id;

        if (change.type == DocumentChangeType.added) {
          if (!_readDocuments.contains(key)) {
            print('[AlertManager] read_documents updated live: Added $key');
            _readDocuments.add(key);

            _unreadNotifications.removeWhere((e) => '${e.collection}_${e.id}' == key);
            notifyListeners();

            _checkAndStopAlertIfNone();
          }
        }
      }
    });
  }

  Future<void> _startAlertSound() async {
    if (_isPlaying) {
      print('[AlertManager] SOUND_ALREADY_PLAYING - skipping restart');
      return;
    }

    if (_unreadNotifications.isEmpty) {
      print('[AlertManager] No unread notifications, not starting alert sound.');
      return;
    }

    _isPlaying = true;
    _stopTimer?.cancel();

    try {
      print('[AlertManager] 🔔 Playing alert sound...');
      await _player.play(AssetSource('sounds/alert.mp3'), volume: 1.0);
    } catch (e) {
      print('[AlertManager] SOUND_ERROR: $e');
    }

    _stopTimer = Timer(const Duration(seconds: 30), () {
      print('[AlertManager] 30 seconds elapsed - auto stopping alert sound.');
      stopAlertSound();
    });
  }

  void stopAlertSound() {
    _stopTimer?.cancel();
    _player.stop();
    _isPlaying = false;
    print('[AlertManager] 🔕 Alert sound stopped');
    notifyListeners();
  }

  Future<void> markAsRead(NotificationEntry entry) async {
    final key = '${entry.collection}_${entry.id}';
    print('[AlertManager] ✅ markAsRead() STARTED for $key');

    try {
      _unreadNotifications.removeWhere((e) => e.id == entry.id && e.collection == entry.collection);
      print('[AlertManager] ✅ Removed locally: $key');

      await firestore.collection('read_documents').doc(key).set({
        'collection': entry.collection,
        'docId': entry.id,
        'readAt': FieldValue.serverTimestamp(),
      });
      print('[AlertManager] ✅ Written to read_documents: $key');

      _readDocuments.add(key);
      print('[AlertManager] ✅ Added to memory: $key');

      notifyListeners();

      _checkAndStopAlertIfNone();
    } catch (e) {
      print('[AlertManager][ERROR] markAsRead failed: $e');
    }
  }

  Future<void> deleteNotification(NotificationEntry entry) async {
    final key = '${entry.collection}_${entry.id}';
    print('[AlertManager] ❌ deleteNotification() STARTED for $key');

    try {
      await firestore.collection(entry.collection).doc(entry.id).delete();
      print('[AlertManager] ❌ Firestore deleted: $key');

      _unreadNotifications.removeWhere((e) => e.id == entry.id && e.collection == entry.collection);
      print('[AlertManager] ❌ Removed locally: $key');

      notifyListeners();

      _checkAndStopAlertIfNone();
    } catch (e) {
      print('[AlertManager][ERROR] deleteNotification failed: $e');
    }
  }

  void showNotificationDialog(BuildContext context) {
    print('[AlertManager] 📣 Showing notification dialog');
    showDialog(
      context: context,
      builder: (context) {
        return ChangeNotifierProvider.value(
          value: this,
          child: const _NotificationDialog(),
        );
      },
    );
  }
}

class NotificationEntry {
  final String id;
  final String collection;
  final Map<String, dynamic> data;

  NotificationEntry({
    required this.id,
    required this.collection,
    required this.data,
  });
}

class AlertBell extends StatelessWidget {
  const AlertBell({super.key});

  @override
  Widget build(BuildContext context) {
    final alertManager = Provider.of<AlertManagerController>(context);

    return GestureDetector(
      onTap: () {
        alertManager.showNotificationDialog(context);
      },
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          const Icon(Icons.notifications, size: 30),
          if (alertManager.unreadCount > 0)
            Positioned(
              right: -4,
              top: -4,
              child: Container(
                padding: const EdgeInsets.all(5),
                decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                child: Text(
                  alertManager.unreadCount.toString(),
                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _NotificationDialog extends StatelessWidget {
  const _NotificationDialog();

  @override
  Widget build(BuildContext context) {
    final alertManager = Provider.of<AlertManagerController>(context);
    print('[AlertManager] 📬 Building Notification Dialog');

    return AlertDialog(
      title: const Text('New Notifications'),
      content: SizedBox(
        width: double.maxFinite,
        height: 300,
        child: alertManager.unreadNotifications.isEmpty
            ? const Center(child: Text('No new notifications'))
            : ListView.builder(
  itemCount: alertManager.unreadNotifications.length,
  itemBuilder: (context, index) {
    final entry = alertManager.unreadNotifications[index];
    return Card(
      child: ListTile(
        title: Text('Collection: ${entry.collection}'),
        subtitle: Text('Doc ID: ${entry.id}'),
        onTap: () {
          Clipboard.setData(ClipboardData(text: entry.id));
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Copied Doc ID to clipboard')),
          );
        },
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.check, color: Colors.green),
              onPressed: () async {
                await alertManager.markAsRead(entry);
                if (alertManager.unreadCount == 0) {
                  alertManager.stopAlertSound();
                  Navigator.of(context).pop();
                }
              },
            ),
            // Delete button is commented out for now
          ],
        ),
      ),
    );
  },
),

      ),
      actions: [
        TextButton(
          onPressed: () {
            alertManager.stopAlertSound();
            Navigator.of(context).pop();
          },
          child: const Text('Stop Alert'),
        ),
      ],
    );
  }
}
