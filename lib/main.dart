import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const CryptoMineApp());
}

class CryptoMineApp extends StatelessWidget {
  const CryptoMineApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Crypto Mine App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.amber),
        useMaterial3: true,
      ),
      home: const MiningHomeScreen(),
    );
  }
}

class MiningHomeScreen extends StatefulWidget {
  const MiningHomeScreen({super.key});

  @override
  State<MiningHomeScreen> createState() => _MiningHomeScreenState();
}

class _MiningHomeScreenState extends State<MiningHomeScreen>
    with WidgetsBindingObserver {
  static const _balanceKey = 'mining_balance';
  static const _isMiningKey = 'is_mining';
  static const _lastTickKey = 'last_mining_tick_ms';

  // کانکرنا خۆکار (هەر 10 چرکەیان 1.00)
  static const int _intervalSeconds = 10;
  static const double _rewardPerInterval = 1.0;

  // زێدەکرن ب دەست لێدانێ (Tap)
  static const double _tapReward = 1.0;

  double _balance = 0.0;
  bool _isMining = false;
  Timer? _uiTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _syncMiningState();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _uiTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncMiningState();
    }
  }

  Future<void> _syncMiningState() async {
    final prefs = await SharedPreferences.getInstance();
    double balance = prefs.getDouble(_balanceKey) ?? 0.0;
    final isMining = prefs.getBool(_isMiningKey) ?? false;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    int lastTickMs = prefs.getInt(_lastTickKey) ?? nowMs;

    if (isMining) {
      final elapsedSeconds = ((nowMs - lastTickMs) / 1000).floor();
      if (elapsedSeconds >= _intervalSeconds) {
        final ticks = elapsedSeconds ~/ _intervalSeconds;
        balance += ticks * _rewardPerInterval;
        lastTickMs += ticks * _intervalSeconds * 1000;

        await prefs.setDouble(_balanceKey, balance);
        await prefs.setInt(_lastTickKey, lastTickMs);
      }
      _startUiTimer();
    } else {
      _uiTimer?.cancel();
    }

    if (!mounted) return;
    setState(() {
      _balance = balance;
      _isMining = isMining;
    });
  }

  void _startUiTimer() {
    _uiTimer?.cancel();
    _uiTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _syncMiningState();
    });
  }

  Future<void> _tapMine() async {
    final prefs = await SharedPreferences.getInstance();
    final nextBalance = _balance + _tapReward;
    await prefs.setDouble(_balanceKey, nextBalance);

    if (!mounted) return;
    setState(() {
      _balance = nextBalance;
    });
  }

  Future<void> _toggleMining() async {
    final prefs = await SharedPreferences.getInstance();
    final nowMs = DateTime.now().millisecondsSinceEpoch;

    if (!_isMining) {
      await prefs.setBool(_isMiningKey, true);
      await prefs.setInt(_lastTickKey, nowMs);
      _startUiTimer();
      if (!mounted) return;
      setState(() {
        _isMining = true;
      });
    } else {
      await _syncMiningState();
      await prefs.setBool(_isMiningKey, false);
      _uiTimer?.cancel();
      if (!mounted) return;
      setState(() {
        _isMining = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Crypto Mine App')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('Balance', style: TextStyle(fontSize: 18)),
            const SizedBox(height: 8),
            Text(
              _balance.toStringAsFixed(2),
              style: const TextStyle(fontSize: 36, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              _isMining
                  ? 'Mining active (auto-saving)'
                  : 'Mining stopped',
              style: const TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              height: 64,
              child: FilledButton.icon(
                onPressed: _tapMine,
                icon: const Icon(Icons.touch_app),
                label: Text('Tap to Mine (+${_tapReward.toStringAsFixed(2)})'),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _toggleMining,
                child: Text(_isMining ? 'Stop Mining' : 'Start Mining'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
