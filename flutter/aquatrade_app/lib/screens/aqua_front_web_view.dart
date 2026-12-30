import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';

class AquaFrontWebView extends StatefulWidget {
  const AquaFrontWebView({super.key});

  @override
  State<AquaFrontWebView> createState() => _AquaFrontWebViewState();
}

class _AquaFrontWebViewState extends State<AquaFrontWebView> {
  late final WebViewController _controller;
  HttpServer? _assetServer;
  bool _isLoading = true;
  bool _isReady = false;
  String? _loadError;

  static const _assetPrefix = 'assets/aquafront/';

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) {
            if (mounted) {
              setState(() {
                _isLoading = true;
                _loadError = null;
              });
            }
          },
          onPageFinished: (_) {
            if (mounted) setState(() => _isLoading = false);
          },
          onWebResourceError: (error) {
            if (error.isForMainFrame == true && mounted) {
              setState(() {
                _isLoading = false;
                _loadError = error.description;
              });
            }
          },
        ),
      );
    _startBundledWebApp();
  }

  Future<void> _startBundledWebApp() async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      final appAssets = manifest
          .listAssets()
          .where((path) => path.startsWith(_assetPrefix))
          .toSet();
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      _assetServer = server;
      unawaited(_serveAssets(server, appAssets));

      final url = Uri(
        scheme: 'http',
        host: '127.0.0.1',
        port: server.port,
        path: '/login',
      );
      await _controller.loadRequest(url);
      if (mounted) setState(() => _isReady = true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _loadError = error.toString();
        });
      }
    }
  }

  Future<void> _serveAssets(HttpServer server, Set<String> appAssets) async {
    await for (final request in server) {
      unawaited(_respondWithAsset(request, appAssets));
    }
  }

  Future<void> _respondWithAsset(
    HttpRequest request,
    Set<String> appAssets,
  ) async {
    final relativePath = Uri.decodeComponent(request.uri.path)
        .replaceFirst(RegExp(r'^/+'), '');
    var assetPath = '$_assetPrefix$relativePath';
    if (relativePath.isEmpty || !appAssets.contains(assetPath)) {
      final hasFileExtension = relativePath.split('/').last.contains('.');
      if (hasFileExtension) {
        request.response.statusCode = HttpStatus.notFound;
        await request.response.close();
        return;
      }
      assetPath = '${_assetPrefix}index.html';
    }

    try {
      final data = await rootBundle.load(assetPath);
      request.response.headers.set(
        HttpHeaders.contentTypeHeader,
        _contentTypeFor(assetPath),
      );
      request.response.headers.set(HttpHeaders.cacheControlHeader, 'no-cache');
      request.response.add(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      );
    } catch (_) {
      request.response.statusCode = HttpStatus.notFound;
    }
    await request.response.close();
  }

  String _contentTypeFor(String path) {
    switch (path.split('.').last.toLowerCase()) {
      case 'html':
        return 'text/html; charset=utf-8';
      case 'js':
        return 'text/javascript; charset=utf-8';
      case 'css':
        return 'text/css; charset=utf-8';
      case 'json':
        return 'application/json; charset=utf-8';
      case 'svg':
        return 'image/svg+xml';
      case 'png':
        return 'image/png';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'ico':
        return 'image/x-icon';
      case 'woff':
        return 'font/woff';
      case 'woff2':
        return 'font/woff2';
      default:
        return 'application/octet-stream';
    }
  }

  Future<bool> _handleBack() async {
    if (await _controller.canGoBack()) {
      await _controller.goBack();
      return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (!didPop) await _handleBack();
      },
      child: Scaffold(
        body: SafeArea(
          child: Stack(
            children: [
              if (_isReady) WebViewWidget(controller: _controller),
              if (_isLoading)
                const Center(child: CircularProgressIndicator()),
              if (_loadError != null)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.wifi_off, size: 40),
                        const SizedBox(height: 12),
                        const Text(
                          'Không tải được giao diện AquaTrade. Hãy kiểm tra Mac và iPhone cùng Wi-Fi, rồi bật AquaFront trên Mac.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: () => _controller.reload(),
                          child: const Text('Thử lại'),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _assetServer?.close(force: true);
    super.dispose();
  }
}
