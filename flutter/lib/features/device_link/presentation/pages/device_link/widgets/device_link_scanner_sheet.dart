import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// برگه اسکن QR برای خواندن کد اتصال از وب یا تلویزیون.
class DeviceLinkScannerSheet extends StatelessWidget {
  const DeviceLinkScannerSheet({
    super.key,
    required this.extractCode,
    required this.onDetected,
  });

  final String? Function(String raw) extractCode;
  final ValueChanged<String> onDetected;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .62,
        child: Column(children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Text(
              'QR صفحه وب یا تلویزیون را داخل کادر قرار دهید',
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: MobileScanner(
                onDetect: (capture) {
                  for (final barcode in capture.barcodes) {
                    final raw = barcode.rawValue;
                    if (raw == null || raw.isEmpty) continue;
                    final found = extractCode(raw);
                    if (found != null) {
                      onDetected(found);
                      return;
                    }
                  }
                },
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
