// alert.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AlertManager extends StatefulWidget {
  final Widget child;
  const AlertManager({super.key, required this.child});

  @override
  State<AlertManager> createState() => _AlertManagerState();
}

class _AlertManagerState extends State<AlertManager> {
  final AudioPlayer _player = AudioPlayer();
  final List<String> _alertedDocIds = [];
  final List<Map<String, dynamic>> _alertQueue = [];
  Timer? _autoStopTimer;
  bool _isPlaying = false;

  final List<String> _collectionsToListen = [
    'kyc_submissions',
    'mtn_payments',
    'momo',
    'om',
    'camtel',
    'fund_transactions',
    'western_union',
    'transactions',
  ];

  @override
  void initState() {
    super.initState();
    _loadStoredAlerts();
    _listenToCollections();
  }

  void _loadStoredAlerts() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getStringList('unread_alerts') ?? [];
    setState(() {
      _alertedDocIds.addAll(stored);
    });
  }

  void _storeAlert(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getStringList('unread_alerts') ?? [];
    if (!stored.contains(id)) {
      stored.add(id);
      await prefs.setStringList('unread_alerts', stored);
    }
  }

  void _listenToCollections() {
    for (final col in _collectionsToListen) {
      FirebaseFirestore.instance.collection(col).snapshots().listen((snapshot) {
        for (var docChange in snapshot.docChanges) {
          if (docChange.type == DocumentChangeType.added) {
            final docId = docChange.doc.id;
            if (!_alertedDocIds.contains(docId)) {
              _alertedDocIds.add(docId);
              _storeAlert(docId);
              _alertQueue.add({
                'collection': col,
                'docId': docId,
                'timestamp': DateTime.now().toIso8601String(),
              });
              _playAlertSound();
            }
          }
        }
      });
    }
  }

  void _playAlertSound() async {
    if (_isPlaying) return;
    _isPlaying = true;
    try {
      await _player.setAsset('assets/sounds/alert.mp3');
      _player.setLoopMode(LoopMode.one);
      _player.play();

      _autoStopTimer = Timer(const Duration(seconds: 30), () {
        _stopAlertSound();
      });
    } catch (e) {
      debugPrint('[AlertManager] Sound error: $e');
    }
  }

  void _stopAlertSound() {
    _player.stop();
    _isPlaying = false;
    _autoStopTimer?.cancel();
  }

  @override
  void dispose() {
    _player.dispose();
    _autoStopTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}
