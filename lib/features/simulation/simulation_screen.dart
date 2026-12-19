import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// WingLabs AI Simulation (itch.io) app ke andar khulti hai.
/// Back dabane par seedha app par wapas.
class SimulationScreen extends StatefulWidget {
  const SimulationScreen({super.key});

  /// Link badalna ho to sirf yahan badlo.
  static const url = 'https://itch.io/embed-upload/21586963?color=333333';

  @override
  State<SimulationScreen> createState() => _SimulationScreenState();
}

class _SimulationScreenState extends State<SimulationScreen> {
  late final WebViewController _c;
  int _progress = 0;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    // Game ke liye landscape bhi allow.
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    _c = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(NavigationDelegate(
        onProgress: (p) => setState(() => _progress = p),
        onPageStarted: (_) => setState(() => _failed = false),
        onWebResourceError: (e) {
          if (e.isForMainFrame ?? true) setState(() => _failed = true);
        },
      ))
      ..clearCache()
      ..loadRequest(Uri.parse(SimulationScreen.url));
  }

  @override
  void dispose() {
    // Baaki app dobara portrait.
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    super.dispose();
  }

  void _reload() {
    setState(() => _failed = false);
    _c.clearCache();
    _c.loadRequest(Uri.parse(SimulationScreen.url));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Simulation'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _reload),
        ],
        bottom: _progress < 100 && !_failed
            ? PreferredSize(
                preferredSize: const Size.fromHeight(3),
                child: LinearProgressIndicator(value: _progress / 100, minHeight: 3),
              )
            : null,
      ),
      body: _failed
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.wifi_off_rounded, size: 48),
                  const SizedBox(height: 12),
                  const Text('Could not load the simulation.'),
                  const SizedBox(height: 12),
                  FilledButton(onPressed: _reload, child: const Text('Try again')),
                ],
              ),
            )
          : WebViewWidget(controller: _c),
    );
  }
}
