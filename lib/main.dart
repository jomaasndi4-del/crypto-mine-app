import 'package:flutter/material.dart';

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

class _MiningHomeScreenState extends State<MiningHomeScreen> {
  double _balance = 0.0;
  bool _isMining = false;

  void _toggleMining() {
    setState(() {
      _isMining = !_isMining;
      if (_isMining) {
        _balance += 0.25;
      }
    });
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
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _toggleMining,
                child: Text(_isMining ? 'Mining Active (+0.25)' : 'Start Mining'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
