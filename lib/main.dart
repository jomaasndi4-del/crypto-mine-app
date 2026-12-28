import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const String supabaseUrl = 'https://eurlouwbcfoscgpjrhm.supabase.co';
const String supabaseAnonKey = 'YOUR_SUPABASE_PUBLISHABLE_OR_ANON_KEY';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: supabaseUrl,
    anonKey: supabaseAnonKey,
  );
  runApp(const CryptoMineApp());
}

class CryptoMineApp extends StatelessWidget {
  const CryptoMineApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Crypto Mine App',
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF7A5C12),
        useMaterial3: true,
      ),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Supabase.instance.client.auth;
    return StreamBuilder<AuthState>(
      stream: auth.onAuthStateChange,
      initialData: AuthState(
        AuthChangeEvent.initialSession,
        auth.currentSession,
      ),
      builder: (context, snapshot) {
        final session = snapshot.data?.session ?? auth.currentSession;
        if (session == null) {
          return const LoginPage();
        }
        return const HomeShellPage();
      },
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _loading = false;
  String? _message;
  bool _isError = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit({required bool isSignUp}) async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.length < 6) {
      setState(() {
        _isError = true;
        _message = 'Email و Password (کێمتر نەبیت ژ 6 پیتان) بنڤیسە.';
      });
      return;
    }

    setState(() {
      _loading = true;
      _message = null;
      _isError = false;
    });

    try {
      final auth = Supabase.instance.client.auth;
      if (isSignUp) {
        final res = await auth.signUp(email: email, password: password);
        if (!mounted) return;
        if (res.session == null) {
          setState(() {
            _isError = false;
            _message =
                'هەژمار هاتە چێکرن. گەر Confirm email چالاک بیت، ئیمێلێ خۆ پشتراست بکە و پاشی Sign In بکە.';
          });
        }
      } else {
        await auth.signInWithPassword(email: email, password: password);
      }
    } on AuthException catch (e) {
      if (mounted) {
        setState(() {
          _isError = true;
          _message = e.message;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isError = true;
          _message = 'هەڵە: $e';
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Crypto Mine - Login')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Crypto Mine App',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Password',
                  border: OutlineInputBorder(),
                ),
              ),
              if (_message != null) ...[
                const SizedBox(height: 12),
                Text(
                  _message!,
                  style: TextStyle(
                    color: _isError ? Colors.red : Colors.green.shade700,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _loading ? null : () => _submit(isSignUp: false),
                child: _loading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Sign In'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: _loading ? null : () => _submit(isSignUp: true),
                child: const Text('Create Account'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HomeShellPage extends StatefulWidget {
  const HomeShellPage({super.key});

  @override
  State<HomeShellPage> createState() => _HomeShellPageState();
}

class _HomeShellPageState extends State<HomeShellPage> {
  int _index = 0;
  bool _loading = true;
  bool _saving = false;
  double _balance = 0;
  String? _inviteCode;
  String? _walletAddress;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      var data = await client
          .from('profiles')
          .select('balance, invite_code, wallet_address')
          .eq('id', user.id)
          .maybeSingle();

      if (data == null) {
        final generatedCode =
            'M-${user.id.substring(0, 6).toUpperCase()}';
        await client.from('profiles').upsert({
          'id': user.id,
          'email': user.email,
          'balance': 0,
          'invite_code': generatedCode,
        });
        data = await client
            .from('profiles')
            .select('balance, invite_code, wallet_address')
            .eq('id', user.id)
            .maybeSingle();
      }

      if (!mounted) return;
      setState(() {
        _balance = (data?['balance'] as num?)?.toDouble() ?? 0;
        _inviteCode = data?['invite_code'] as String? ??
            'M-${user.id.substring(0, 6).toUpperCase()}';
        _walletAddress = data?['wallet_address'] as String? ?? '';
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'نەهات خوێندن: $e';
        _loading = false;
      });
    }
  }

  Future<void> _tapToMine() async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null || _saving) return;

    final nextBalance = _balance + 1.0;
    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await client
          .from('profiles')
          .update({'balance': nextBalance})
          .eq('id', user.id);

      if (!mounted) return;
      setState(() => _balance = nextBalance);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'پاشەکەفت نەبوو: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _saveWallet(String address) async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) return;

    setState(() => _saving = true);
    try {
      final clean = address.trim();
      await client
          .from('profiles')
          .update({'wallet_address': clean})
          .eq('id', user.id);
      if (!mounted) return;
      setState(() => _walletAddress = clean);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Wallet پاشەکەفت بوو')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('هەڵە: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    final pages = [
      _MiningTab(
        loading: _loading,
        saving: _saving,
        balance: _balance,
        error: _error,
        onMine: _tapToMine,
        onRefresh: _loadProfile,
      ),
      _WalletTab(
        balance: _balance,
        walletAddress: _walletAddress ?? '',
        saving: _saving,
        onSave: _saveWallet,
      ),
      _InviteTab(inviteCode: _inviteCode ?? '-'),
      _AccountTab(
        email: user?.email ?? '',
        userId: user?.id ?? '',
        onSignOut: () => Supabase.instance.client.auth.signOut(),
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Crypto Mine App'),
        actions: [
          IconButton(
            onPressed: _loadProfile,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
          IconButton(
            onPressed: () => Supabase.instance.client.auth.signOut(),
            icon: const Icon(Icons.logout),
            tooltip: 'Sign Out',
          ),
        ],
      ),
      body: pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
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

class _MiningTab extends StatelessWidget {
  final bool loading;
  final bool saving;
  final double balance;
  final String? error;
  final VoidCallback onMine;
  final VoidCallback onRefresh;

  const _MiningTab({
    required this.loading,
    required this.saving,
    required this.balance,
    required this.error,
    required this.onMine,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(child: CircularProgressIndicator());
    }
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('Balance', style: TextStyle(fontSize: 18)),
          const SizedBox(height: 8),
          Text(
            balance.toStringAsFixed(2),
            style: const TextStyle(fontSize: 42, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text('Cloud sync active (Supabase profiles)'),
          if (error != null) ...[
            const SizedBox(height: 12),
            Text(
              error!,
              style: const TextStyle(color: Colors.red),
              textAlign: TextAlign.center,
            ),
          ],
          const SizedBox(height: 28),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: FilledButton.icon(
              onPressed: saving ? null : onMine,
              icon: const Icon(Icons.touch_app),
              label: Text(saving ? 'Saving...' : 'Tap to Mine (+1.00)'),
            ),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: onRefresh,
            child: const Text('Sync Balance Now'),
          ),
        ],
      ),
    );
  }
}

class _WalletTab extends StatefulWidget {
  final double balance;
  final String walletAddress;
  final bool saving;
  final Future<void> Function(String) onSave;

  const _WalletTab({
    required this.balance,
    required this.walletAddress,
    required this.saving,
    required this.onSave,
  });

  @override
  State<_WalletTab> createState() => _WalletTabState();
}

class _WalletTabState extends State<_WalletTab> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.walletAddress);
  }

  @override
  void didUpdateWidget(covariant _WalletTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.walletAddress != widget.walletAddress &&
        _controller.text != widget.walletAddress) {
      _controller.text = widget.walletAddress;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Text('Available Balance'),
                  const SizedBox(height: 6),
                  Text(
                    widget.balance.toStringAsFixed(2),
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _controller,
            decoration: const InputDecoration(
              labelText: 'Wallet Address',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: widget.saving ? null : () => widget.onSave(_controller.text),
            child: const Text('Save Wallet'),
          ),
        ],
      ),
    );
  }
}

class _InviteTab extends StatelessWidget {
  final String inviteCode;
  const _InviteTab({required this.inviteCode});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Your Invite Code'),
                const SizedBox(height: 12),
                SelectableText(
                  inviteCode,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AccountTab extends StatelessWidget {
  final String email;
  final String userId;
  final VoidCallback onSignOut;

  const _AccountTab({
    required this.email,
    required this.userId,
    required this.onSignOut,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            title: const Text('Email'),
            subtitle: Text(email.isEmpty ? '-' : email),
          ),
          ListTile(
            title: const Text('User ID'),
            subtitle: SelectableText(userId.isEmpty ? '-' : userId),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: onSignOut,
            icon: const Icon(Icons.logout),
            label: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }
}
