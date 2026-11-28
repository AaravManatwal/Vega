import 'dart:ui' show FontFeature;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:uuid/uuid.dart';
import '../core/browser_share_server.dart';
import '../models/transfer_models.dart';
import '../state/app_state.dart';
import '../l10n/vega_strings.dart';
import '../widgets/heritage/heritage_page.dart';
import '../widgets/heritage/heritage_palette.dart';
import '../widgets/heritage/heritage_panel.dart';
import '../widgets/heritage/saffron_button.dart';

class BrowserShareScreen extends ConsumerStatefulWidget {
  const BrowserShareScreen({super.key});

  @override
  ConsumerState<BrowserShareScreen> createState() => _BrowserShareScreenState();
}

class _BrowserShareScreenState extends ConsumerState<BrowserShareScreen> {
  final List<SharedBrowserFile> _files = [];

  @override
  void initState() {
    super.initState();
    // Keep the list when the screen is reopened while sharing is still on.
    _files.addAll(ref.read(vegaProvider.notifier).browserServer.sharedFiles);
  }

  Future<void> _pickFiles() async {
    final result = await FilePicker.platform.pickFiles(allowMultiple: true);
    if (result == null) return;
    setState(() {
      for (final f in result.files) {
        if (f.path != null) {
          _files.add(
            SharedBrowserFile(
              id: const Uuid().v4(),
              name: f.name,
              path: f.path!,
              size: f.size,
            ),
          );
        }
      }
    });
    final controller = ref.read(vegaProvider.notifier);
    if (_files.isEmpty) return;
    if (ref.read(vegaProvider).isBrowserPortalRunning) {
      controller.updateSharedBrowserFiles(_files);
    } else {
      // First pick starts sharing, so the address and PIN appear right away.
      await controller.toggleBrowserPortal(_files);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(vegaProvider);
    final controller = ref.read(vegaProvider.notifier);
    final s = VegaStrings(state.settings.isHindi);
    final p = HeritagePalette.of(context);
    final ip = state.localIps.isNotEmpty ? state.localIps.first : '127.0.0.1';
    final port = state.browserPortalPort ?? 8080;
    final pin = controller.browserServer.accessKey;
    final shortUrl = '$ip:$port';
    final url = 'http://$ip:$port/?k=$pin';
    final running = state.isBrowserPortalRunning;

    return HeritagePage(
      title: s.t('Browser & Windows Share', 'ब्राउज़र और विंडोज़ शेयर'),
      subtitle: s.t('No install needed, over local Wi-Fi', 'बिना इंस्टॉल, लोकल Wi-Fi पर'),
      child: ListView(
        children: [
          SaffronButton(
            label: s.t('Choose files to send to laptop', 'लैपटॉप पर भेजने की फ़ाइलें चुनें'),
            icon: Icons.upload_file_rounded,
            onPressed: _pickFiles,
          ),
          const SizedBox(height: 8),
          Text(
            s.t(
              '1. Choose files here   2. Open the address on the laptop   3. Download them there. To send from laptop to phone, use the upload box on the laptop page.',
              '1. यहाँ फ़ाइलें चुनें   2. लैपटॉप पर यह पता खोलें   3. वहाँ से डाउनलोड करें। लैपटॉप से फ़ोन पर भेजने के लिए लैपटॉप पेज का अपलोड बॉक्स इस्तेमाल करें।',
            ),
            textAlign: TextAlign.center,
            style: TextStyle(color: p.textMuted, fontSize: 12.5, height: 1.4),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFB300).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFFFB300).withValues(alpha: 0.5)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline_rounded, size: 18, color: Color(0xFFFFB300)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    s.t(
                      'Browser share is not encrypted. Use it only on your own Wi-Fi or hotspot, never on public Wi-Fi.',
                      'ब्राउज़र शेयर एन्क्रिप्टेड नहीं है। इसे सिर्फ़ अपने Wi-Fi या हॉटस्पॉट पर इस्तेमाल करें, पब्लिक Wi-Fi पर कभी नहीं।',
                    ),
                    style: TextStyle(color: p.text, fontSize: 12.5, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          HeritagePanel(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Text(
                  s.t(
                    'On the same Wi-Fi or hotspot, type this short address in the browser, or scan the QR (no PIN needed):',
                    'इसी Wi-Fi या हॉटस्पॉट पर ब्राउज़र में यह छोटा पता लिखें, या QR स्कैन करें (PIN नहीं चाहिए):',
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: p.textMuted, fontSize: 13.5, height: 1.4),
                ),
                const SizedBox(height: 14),
                if (running) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: QrImageView(data: url, size: 180),
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: shortUrl));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(s.t('Address copied', 'पता कॉपी हुआ'))),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                      decoration: BoxDecoration(
                        color: p.field,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: p.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              shortUrl,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: p.text,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(Icons.copy_rounded, size: 16, color: p.accentText),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    s.t('Then enter this PIN', 'फिर यह PIN डालें'),
                    style: TextStyle(color: p.textMuted, fontSize: 13),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${pin.substring(0, 3)} ${pin.substring(3)}',
                    style: TextStyle(
                      color: p.accentText,
                      fontSize: 34,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 4,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                if (running)
                  OutlinedButton.icon(
                    onPressed: () => controller.toggleBrowserPortal(_files),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(50),
                      foregroundColor: p.text,
                      side: BorderSide(color: p.border),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
                    ),
                    icon: const Icon(Icons.stop_circle_outlined),
                    label: Text(s.t('Stop sharing', 'शेयरिंग बंद करें'),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                  )
                else
                  SaffronButton(
                    label: s.t('Start sharing', 'शेयरिंग शुरू करें'),
                    icon: Icons.play_arrow_rounded,
                    onPressed: () => controller.toggleBrowserPortal(_files),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          HeritagePanel(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.t('Shared to browser (${_files.length})',
                            'ब्राउज़र पर शेयर (${_files.length})'),
                        style: TextStyle(
                            color: p.text, fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                    ),
                    TextButton.icon(
                      style: TextButton.styleFrom(foregroundColor: p.accentText),
                      onPressed: _pickFiles,
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: Text(s.t('Add files', 'फ़ाइलें जोड़ें')),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (_files.isEmpty)
                  Text(
                    s.t(
                      'Add files from this phone to download them in the PC browser. Files uploaded from the PC are saved to Downloads/Vega.',
                      'इस फ़ोन की फ़ाइलें जोड़ें ताकि PC के ब्राउज़र से डाउनलोड हो सकें। PC से भेजी गई फ़ाइलें Downloads/Vega में सेव होती हैं।',
                    ),
                    style: TextStyle(fontSize: 13, color: p.textMuted, height: 1.4),
                  )
                else
                  ..._files.map(
                    (f) => Container(
                      margin: const EdgeInsets.only(top: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: p.tile,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: p.softBorder),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.insert_drive_file_outlined, color: p.accentText),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  f.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      color: p.text, fontWeight: FontWeight.w600),
                                ),
                                Text(
                                  formatBytes(f.size),
                                  style: TextStyle(color: p.textMuted, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
