import 'package:flutter/material.dart';
import '../../core/network/api_client.dart';

Future<void> showServerConfigDialog(
  BuildContext context, {
  VoidCallback? onSaved,
}) async {
  final apiController = TextEditingController(
    text: ApiClient.apiBaseUrl == ApiClient.defaultApiBaseUrl
        ? ''
        : ApiClient.apiBaseUrl.replaceFirst(RegExp(r'\/api\/v1$'), ''),
  );
  final cctvController = TextEditingController(
    text: ApiClient.cctvBaseUrl == ApiClient.defaultCctvBaseUrl
        ? ''
        : ApiClient.cctvBaseUrl,
  );

  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.indigo.shade50,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.dns_rounded, color: Colors.indigo),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Konfigurasi Server',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Kosongkan untuk menggunakan default localhost, atau masukkan IP laptop / domain tunnel.',
              style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: apiController,
              keyboardType: TextInputType.url,
              onChanged: (val) {
                final trimmed = val.trim();
                if (RegExp(r'^\d+\.\d+\.\d+\.\d+$').hasMatch(trimmed)) {
                  cctvController.text = trimmed;
                }
              },
              decoration: InputDecoration(
                labelText: 'Domain / IP API Laravel',
                hintText: 'localhost atau https://...',
                prefixIcon: const Icon(Icons.cloud_outlined),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: cctvController,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(
                labelText: 'Domain / IP CCTV Flask',
                hintText: 'localhost:5000 atau https://...',
                prefixIcon: const Icon(Icons.videocam_outlined),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Aktif saat ini:\n• API: ${ApiClient.apiBaseUrl}\n• CCTV: ${ApiClient.cctvBaseUrl}',
                style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () async {
            await ApiClient.resetToLocalhost();
            onSaved?.call();
            if (ctx.mounted) {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Server dikembalikan ke default localhost'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            }
          },
          child: const Text('Default Localhost'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Colors.indigo,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onPressed: () async {
            if (apiController.text.trim().isEmpty) {
              await ApiClient.resetToLocalhost();
            } else {
              await ApiClient.setServerConfig(
                apiDomainOrHost: apiController.text,
                cctvDomainOrHost: cctvController.text,
              );
            }
            onSaved?.call();
            if (ctx.mounted) {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Server diatur ke ${ApiClient.apiBaseUrl}'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            }
          },
          child: const Text('Simpan'),
        ),
      ],
    ),
  );
}