  static const _balanceKey = 'mining_balance';

  double _balance = 0.0;
  bool _isMining = false;

  @override
  void initState() {
    super.initState();
    _loadBalance();
  }

  Future<void> _loadBalance() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getDouble(_balanceKey) ?? 0.0;
    if (!mounted) return;
    setState(() {
      _balance = saved;
    });
  }

  Future<void> _toggleMining() async {
    final nextMining = !_isMining;
    final nextBalance = nextMining ? _balance + 1.0 : _balance;

    setState(() {
      _isMining = nextMining;
      _balance = nextBalance;
    });

    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_balanceKey, nextBalance);
  }
