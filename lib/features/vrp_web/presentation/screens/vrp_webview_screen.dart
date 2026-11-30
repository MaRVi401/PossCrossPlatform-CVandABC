import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pos_app/shared/widgets/main_drawer.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

class VrpWebviewScreen extends StatefulWidget {
  const VrpWebviewScreen({super.key});

  @override
  State<VrpWebviewScreen> createState() => _VrpWebviewScreenState();
}

class _VrpWebviewScreenState extends State<VrpWebviewScreen> {
  late final WebViewController _controller;
  bool _isLoading = true;

  static const String _downloadInterceptorJs = '''
    (function() {
      if (window._flutterDownloadHooked) return;
      window._flutterDownloadHooked = true;

      async function forwardBlobToFlutter(url, filename) {
        try {
          const response = await fetch(url);
          const blob = await response.blob();
          const reader = new FileReader();
          reader.onloadend = function() {
            BlobDownloader.postMessage(JSON.stringify({
              filename: filename || 'vrp_export_' + Date.now() + '.json',
              dataUrl: reader.result
            }));
          };
          reader.readAsDataURL(blob);
        } catch (err) {
          console.error('Download intercept failed:', err);
        }
      }

      const origClick = HTMLAnchorElement.prototype.click;
      HTMLAnchorElement.prototype.click = function() {
        if (this.hasAttribute('download') || (this.href && (this.href.startsWith('blob:') || this.href.startsWith('data:')))) {
          forwardBlobToFlutter(this.href, this.getAttribute('download'));
          return;
        }
        return origClick.apply(this, arguments);
      };

      document.addEventListener('click', function(e) {
        const anchor = e.target.closest('a');
        if (anchor && (anchor.hasAttribute('download') || (anchor.href && (anchor.href.startsWith('blob:') || anchor.href.startsWith('data:'))))) {
          e.preventDefault();
          forwardBlobToFlutter(anchor.href, anchor.getAttribute('download'));
        }
      }, true);
    })();
  ''';

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel(
        'BlobDownloader',
        onMessageReceived: _handleBlobDownload,
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) {
            if (mounted) setState(() => _isLoading = true);
          },
          onPageFinished: (_) async {
            if (mounted) setState(() => _isLoading = false);
            await _controller.runJavaScript(_downloadInterceptorJs);
          },
          onWebResourceError: (error) {
            debugPrint('WebView error: ${error.description}');
          },
        ),
      );

    _configureAndroidFileChooser();
    _controller.loadRequest(Uri.parse('https://vrphybridapp.vercel.app/'));
  }

  void _showDownloadAlert({
    required bool isSuccess,
    required String title,
    required String subtitle,
  }) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        padding: EdgeInsets.zero,
        duration: const Duration(seconds: 4),
        content: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFF1E293B),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSuccess
                  ? const Color(0xFF10B981).withValues(alpha: 0.5)
                  : const Color(0xFFEF4444).withValues(alpha: 0.5),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isSuccess
                      ? const Color(0xFF10B981).withValues(alpha: 0.16)
                      : const Color(0xFFEF4444).withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isSuccess
                      ? Icons.check_circle_rounded
                      : Icons.error_outline_rounded,
                  color: isSuccess
                      ? const Color(0xFF34D399)
                      : const Color(0xFFF87171),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFCBD5E1),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () =>
                    ScaffoldMessenger.of(context).hideCurrentSnackBar(),
                icon: const Icon(
                  Icons.close_rounded,
                  color: Color(0xFF94A3B8),
                  size: 18,
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleBlobDownload(JavaScriptMessage message) async {
    try {
      final Map<String, dynamic> payload = jsonDecode(message.message);
      final String rawName =
          (payload['filename'] as String?) ?? 'vrp_export.json';
      final String dataUrl = payload['dataUrl'] as String;

      final int commaIndex = dataUrl.indexOf(',');
      if (commaIndex == -1) return;

      final bytes = base64Decode(dataUrl.substring(commaIndex + 1));
      final safeName = rawName.replaceAll(RegExp(r'[^\w\.\-]'), '_');

      String locationLabel = 'Folder Download';
      Directory targetDir = Directory('/storage/emulated/0/Download');
      if (!await targetDir.exists()) {
        targetDir = await getApplicationDocumentsDirectory();
        locationLabel = 'Penyimpanan Aplikasi';
      }

      File outFile = File('${targetDir.path}/$safeName');
      try {
        await outFile.writeAsBytes(bytes);
      } catch (_) {
        final fallbackDir = await getApplicationDocumentsDirectory();
        outFile = File('${fallbackDir.path}/$safeName');
        await outFile.writeAsBytes(bytes);
        locationLabel = 'Penyimpanan Aplikasi';
      }

      _showDownloadAlert(
        isSuccess: true,
        title: 'File Berhasil Diunduh',
        subtitle: '$safeName • $locationLabel',
      );
    } catch (e) {
      debugPrint('Save download error: $e');
      _showDownloadAlert(
        isSuccess: false,
        title: 'Gagal Mengunduh File',
        subtitle: 'Terjadi kesalahan saat menyimpan berkas ke perangkat.',
      );
    }
  }

  void _configureAndroidFileChooser() {
    if (Platform.isAndroid &&
        _controller.platform is AndroidWebViewController) {
      final androidController =
          _controller.platform as AndroidWebViewController;
      androidController.setOnShowFileSelector(_onShowFileSelector);
    }
  }

  Future<List<String>> _onShowFileSelector(FileSelectorParams params) async {
    try {
      if (params.mode == FileSelectorMode.openMultiple) {
        final List<PlatformFile> files = await FilePicker.pickFiles(
          type: FileType.any,
        );
        return files
            .where((file) => file.path != null)
            .map((file) => Uri.file(file.path!).toString())
            .toList();
      }

      final PlatformFile? file = await FilePicker.pickFile(
        type: FileType.any,
      );
      if (file?.path != null) {
        return [Uri.file(file!.path!).toString()];
      }

      return [];
    } catch (e) {
      debugPrint('File picker error: $e');
      return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('VRP Hybrid App'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _controller.reload(),
          ),
        ],
      ),
      drawer: const MainDrawer(currentRoute: 'vrp_web'),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_isLoading)
            const Center(
              child: CircularProgressIndicator(),
            ),
        ],
      ),
    );
  }
}