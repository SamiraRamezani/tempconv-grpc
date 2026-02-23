import 'package:flutter/material.dart';
import 'package:frontend/services/api_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ApiService _api = ApiService();
  final _cController = TextEditingController();
  final _fController = TextEditingController();
  String? _error;
  bool _loading = false;

  @override
  void dispose() {
    _cController.dispose();
    _fController.dispose();
    super.dispose();
  }

  Future<void> _cToF() async {
    final cStr = _cController.text.trim();
    if (cStr.isEmpty) {
      setState(() {
        _error = 'Enter a Celsius value';
        _fController.clear();
      });
      return;
    }
    final c = double.tryParse(cStr);
    if (c == null) {
      setState(() {
        _error = 'Invalid number';
        _fController.clear();
      });
      return;
    }
    setState(() {
      _error = null;
      _loading = true;
    });
    try {
      final f = await _api.celsiusToFahrenheit(c);
      if (mounted) {
        setState(() {
          _fController.text = f.toStringAsFixed(2);
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Backend error: $e';
          _fController.clear();
          _loading = false;
        });
      }
    }
  }

  Future<void> _fToC() async {
    final fStr = _fController.text.trim();
    if (fStr.isEmpty) {
      setState(() {
        _error = 'Enter a Fahrenheit value';
        _cController.clear();
      });
      return;
    }
    final f = double.tryParse(fStr);
    if (f == null) {
      setState(() {
        _error = 'Invalid number';
        _cController.clear();
      });
      return;
    }
    setState(() {
      _error = null;
      _loading = true;
    });
    try {
      final c = await _api.fahrenheitToCelsius(f);
      if (mounted) {
        setState(() {
          _cController.text = c.toStringAsFixed(2);
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Backend error: $e';
          _cController.clear();
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Temperature Converter'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Convert between Celsius and Fahrenheit',
                  style: Theme.of(context).textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                TextField(
                  controller: _cController,
                  decoration: const InputDecoration(
                    labelText: 'Celsius',
                    border: OutlineInputBorder(),
                    suffixText: '°C',
                  ),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  onSubmitted: (_) => _cToF(),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    FilledButton(
                      onPressed: _loading ? null : _cToF,
                      child: const Text('C → F'),
                    ),
                    const SizedBox(width: 16),
                    FilledButton(
                      onPressed: _loading ? null : _fToC,
                      child: const Text('F → C'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _fController,
                  decoration: const InputDecoration(
                    labelText: 'Fahrenheit',
                    border: OutlineInputBorder(),
                    suffixText: '°F',
                  ),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  onSubmitted: (_) => _fToC(),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    _error!,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                    textAlign: TextAlign.center,
                  ),
                ],
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.only(top: 16),
                    child: CircularProgressIndicator(),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
