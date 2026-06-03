import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:path_provider/path_provider.dart';
import 'scorm_bridge.dart';

class ScormPlayerPage extends StatefulWidget {
  final String localHtmlPath;

  const ScormPlayerPage({Key? key, required this.localHtmlPath}) : super(key: key);

  @override
  State<ScormPlayerPage> createState() => _ScormPlayerPageState();
}

class _ScormPlayerPageState extends State<ScormPlayerPage> {
  InAppLocalhostServer? _localhostServer; // Nullable instance managed inside the lifecycle scope
  InAppWebViewController? _webViewController;
  List<String> _liveTransactionFeed = [];
  bool _isServerRunning = false;
  String? _localhostUrl;

  @override
  void initState() {
    super.initState();
    _startLocalHttpServer();
  }

  Future<void> _startLocalHttpServer() async {
    try {
      File htmlFile = File(widget.localHtmlPath);
      // Correctly isolate the parent folder containing all extracted content assets
      String documentRootDirectory = htmlFile.parent.path;

      // FIX: Instantiate the server by passing the root directory configuration directly into the constructor
      _localhostServer = InAppLocalhostServer(
        port: 8080,
        documentRoot: documentRootDirectory,
        directoryIndex: 'story.html',
      );

      // Initialize the localhost server stream instance safely
      await _localhostServer!.start();

      setState(() {
        _isServerRunning = true;
        _localhostUrl = "http://localhost:8080/story.html";
      });
    } catch (e) {
      print("Localhost Server Runtime Error: $e");
    }
  }

  @override
  void dispose() {
    // Gracefully shut down the server thread port when exiting the view to prevent port conflicts
    _localhostServer?.close();
    super.dispose();
  }

  Future<void> _logTransaction(String eventName, dynamic payload) async {
    final directory = await getApplicationDocumentsDirectory();
    final logFile = File('${directory.path}/scorm_transactions_log.json');

    Map<String, dynamic> schemaChange = {
      "timestamp": DateTime.now().toIso8601String(),
      "event": eventName,
      "payload": payload
    };

    List<dynamic> historicLogs = [];
    if (await logFile.exists()) {
      try {
        String dataContent = await logFile.readAsString();
        historicLogs = jsonDecode(dataContent);
      } catch (_) {}
    }

    historicLogs.add(schemaChange);
    await logFile.writeAsString(jsonEncode(historicLogs), flush: true);

    if (mounted) {
      setState(() {
        _liveTransactionFeed.insert(0, "$eventName: ${jsonEncode(payload)}");
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isServerRunning || _localhostUrl == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("SCORM Player (Localhost Domain)"),
        backgroundColor: Colors.blueAccent,
      ),
      body: Column(
        children: [
          Expanded(
            flex: 3,
            child: InAppWebView(
              initialUrlRequest: URLRequest(url: WebUri(_localhostUrl!)),
              initialSettings: InAppWebViewSettings(
                javaScriptEnabled: true,
                domStorageEnabled: true,
                allowFileAccessFromFileURLs: true,
                allowUniversalAccessFromFileURLs: true,
                mixedContentMode: MixedContentMode.MIXED_CONTENT_ALWAYS_ALLOW,
              ),
              onWebViewCreated: (controller) {
                _webViewController = controller;

                controller.addJavaScriptHandler(
                  handlerName: 'ScormTracking',
                  callback: (arguments) {
                    String coreEvent = arguments[0];
                    var trackingPayload = arguments[1];
                    _logTransaction(coreEvent, trackingPayload);
                  },
                );
              },
              onLoadStart: (controller, url) async {
                await controller.evaluateJavascript(source: ScormBridge.javascriptCode);
              },
              onLoadStop: (controller, url) async {
                await controller.evaluateJavascript(source: ScormBridge.javascriptCode);
              },
            ),
          ),
          const Divider(height: 2, color: Colors.black87),
          Container(
            padding: const EdgeInsets.all(8.0),
            color: Colors.grey[900],
            width: double.infinity,
            child: const Text(
              "Local LMS File Storage Ledger Monitor:",
              style: TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            flex: 1,
            child: Container(
              color: Colors.black,
              child: ListView.builder(
                itemCount: _liveTransactionFeed.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                    child: Text(
                      _liveTransactionFeed[index],
                      style: const TextStyle(color: Colors.white, fontFamily: 'monospace', fontSize: 12),
                    ),
                  );
                },
              ),
            ),
          )
        ],
      ),
    );
  }
}