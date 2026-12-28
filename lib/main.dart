import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
      home: const MainShellScreen(),
    );
  }
}

class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen>
    with WidgetsBindingObserver {
  static const _balanceKey = 'mining_balance';
  static const _isMiningKey = 'is_mining';
  static const _lastTickKey = 'last_mining_tick_ms';
  static const _walletKey = 'wallet_address';
  static const _inviteCodeKey = 'invite_code';
  static const _invitedByKey = 'invited_by_code';
  static const _contactKey = 'account_contact';
  static const _nameKey = 'account_name';

  static const int _intervalSeconds = 10;
  static const double _rewardPerInterval = 1.0;
  static const double _tapReward = 1.0;

  int _currentIndex = 0;

  double _balance = 0.0;
  bool _isMining = false;
  Timer? _uiTimer;

  final TextEditingController _walletController = TextEditingController();
  final TextEditingController _inviteApplyController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _contactController = TextEditingController();

  String _myInviteCode = '';
  String _appliedInviteCode = '';
  String _savedWallet = '';
  String _savedName = '';
  String _savedContact = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadAllState();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _uiTimer?.cancel();
    _walletController.dispose();
    _inviteApplyController.dispose();
    _nameController.dispose();
    _contactController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncMiningState();
    }
  }

  Future<void> _loadAllState() async {
    final prefs = await SharedPreferences.getInstance();
    final nowMs = DateTime.now().millisecondsSinceEpoch;

    String inviteCode = prefs.getString(_inviteCodeKey) ?? '';
    if (inviteCode.isEmpty) {
      inviteCode = 'MINE-${(nowMs % 900000 + 100000).toString()}';
      await prefs.setString(_inviteCodeKey, inviteCode);
    }

    final savedWallet = prefs.getString(_walletKey) ?? '';
    final appliedInvite = prefs.getString(_invitedByKey) ?? '';
    final savedName = prefs.getString(_nameKey) ?? '';
    final savedContact = prefs.getString(_contactKey) ?? '';

    _walletController.text = savedWallet;
    _inviteApplyController.text = appliedInvite;
    _nameController.text = savedName;
    _contactController.text = savedContact;

    if (!mounted) return;
    setState(() {
      _myInviteCode = inviteCode;
      _savedWallet = savedWallet;
      _appliedInviteCode = appliedInvite;
      _savedName = savedName;
      _savedContact = savedContact;
    });

    await _syncMiningState();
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

  Future<void> _saveWallet() async {
    final address = _walletController.text.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_walletKey, address);
    if (!mounted) return;
    setState(() => _savedWallet = address);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Wallet address saved')),
    );
  }

  Future<void> _applyInviteCode() async {
    final code = _inviteApplyController.text.trim();
    if (code.isEmpty) return;
    if (_appliedInviteCode.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invite code already applied')),
      );
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    const bonus = 5.0;
    final nextBalance = _balance + bonus;
    await prefs.setString(_invitedByKey, code);
    await prefs.setDouble(_balanceKey, nextBalance);

    if (!mounted) return;
    setState(() {
      _appliedInviteCode = code;
      _balance = nextBalance;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Bonus +5.00 added (local demo)')),
    );
  }

  Future<void> _saveAccount() async {
    final name = _nameController.text.trim();
    final contact = _contactController.text.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_nameKey, name);
    await prefs.setString(_contactKey, contact);

    if (!mounted) return;
    setState(() {
      _savedName = name;
      _savedContact = contact;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Account details saved locally')),
    );
  }

  Widget _buildMiningTab() {
    return Padding(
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
    );
  }

  Widget _buildWalletTab() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Available Balance'),
                  const SizedBox(height: 6),
                  Text(
                    _balance.toStringAsFixed(2),
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _walletController,
            decoration: const InputDecoration(
              labelText: 'Wallet Address (TRC20 / BEP20 / Demo)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _saveWallet,
            child: const Text('Save Wallet'),
          ),
          const SizedBox(height: 16),
          Text(
            _savedWallet.isEmpty
                ? 'No wallet saved yet.'
                : 'Saved: $_savedWallet',
          ),
        ],
      ),
    );
  }

  Widget _buildInviteTab() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Your Invite Code'),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _myInviteCode,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: _myInviteCode));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Code copied')),
                          );
                        },
                        icon: const Icon(Icons.copy),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _inviteApplyController,
            enabled: _appliedInviteCode.isEmpty,
            decoration: const InputDecoration(
              labelText: 'Enter Friend Invite Code (+5.00 demo)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _appliedInviteCode.isEmpty ? _applyInviteCode : null,
            child: Text(
              _appliedInviteCode.isEmpty
                  ? 'Apply Code'
                  : 'Applied: $_appliedInviteCode',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountTab() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Display Name',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _contactController,
            decoration: const InputDecoration(
              labelText: 'Email or Phone Number',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _saveAccount,
            child: const Text('Save Account'),
          ),
          const SizedBox(height: 20),
          const Text(
            'Note: Local storage only. For real login, OTP, and anti-cheat referrals, connect Firebase or Supabase.',
            style: TextStyle(fontSize: 12),
          ),
          if (_savedName.isNotEmpty || _savedContact.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('Profile: $_savedName | $_savedContact'),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final titles = ['Crypto Mine App', 'Wallet', 'Invite', 'Account'];
    final tabs = [
      _buildMiningTab(),
      _buildWalletTab(),
      _buildInviteTab(),
      _buildAccountTab(),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(titles[_currentIndex])),
      body: tabs[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.bolt), label: 'Mining'),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet),
            label: 'Wallet',
          ),
          NavigationDestination(icon: Icon(Icons.group_add), label: 'Invite'),
          NavigationDestination(icon: Icon(Icons.person), label: 'Account'),
        ],
      ),
    );
  }
}
