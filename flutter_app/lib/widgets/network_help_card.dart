import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../l10n/vega_strings.dart';
import '../services/platform_bridge.dart';
import '../state/app_state.dart';
import 'heritage/heritage_palette.dart';

/// Shows what is missing (Wi-Fi off, no common network, permission denied) and
/// opens the right Android settings page. Hides itself when everything is ready.
class NetworkHelpCard extends ConsumerStatefulWidget {
  const NetworkHelpCard({super.key, this.onReady});

  /// Called once when the phone becomes ready (e.g. user turned Wi-Fi on).
  final VoidCallback? onReady;

  @override
  ConsumerState<NetworkHelpCard> createState() => _NetworkHelpCardState();
}

class _NetworkHelpCardState extends ConsumerState<NetworkHelpCard>
    with WidgetsBindingObserver {
  bool _wifiOn = true;
  bool _hasNetwork = true;
  bool _permOk = true;
  bool _permForever = false;
  bool _checked = false;

  bool get _ready => _wifiOn && _permOk;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _check();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  Future<void> _check() async {
    if (!PlatformBridge.isAndroid) return;
    final wasReady = _checked && _ready;
    final wifi = await PlatformBridge.isWifiEnabled();
    final ips = await PlatformBridge.getLocalIpv4Addresses();
    final perm = await Permission.nearbyWifiDevices.status;
    if (!mounted) return;
    setState(() {
      _wifiOn = wifi;
      _hasNetwork = ips.any((ip) => !ip.startsWith('127.'));
      _permOk = perm.isGranted || perm.isLimited;
      _permForever = perm.isPermanentlyDenied;
      _checked = true;
    });
    if (!wasReady && _ready) widget.onReady?.call();
  }

  Future<void> _grant() async {
    if (_permForever) {
      await openAppSettings();
    } else {
      await Permission.nearbyWifiDevices.request();
      await _check();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_checked || _ready) return const SizedBox.shrink();
    final s = VegaStrings(ref.watch(hindiProvider));
    final p = HeritagePalette.of(context);
    final String title;
    final String body;
    if (!_permOk) {
      title = s.t('Allow "Nearby devices"', '"आस-पास के डिवाइस" की अनुमति दें');
      body = s.t(
        'Vega needs this permission to find the other phone. No location is used.',
        'दूसरा फ़ोन खोजने के लिए Vega को यह अनुमति चाहिए। लोकेशन इस्तेमाल नहीं होती।',
      );
    } else {
      title = s.t('Turn on Wi-Fi', 'Wi-Fi चालू करें');
      body = s.t(
        'Turn Wi-Fi on in both phones. You do NOT need a router or internet: the phones connect to each other directly.',
        'दोनों फ़ोन में Wi-Fi चालू करें। राउटर या इंटरनेट की ज़रूरत नहीं: फ़ोन सीधे आपस में जुड़ते हैं।',
      );
    }
    Widget chip(String label, IconData icon, VoidCallback onTap) => ActionChip(
          avatar: Icon(icon, size: 18, color: p.accentText),
          label: Text(label, style: TextStyle(color: p.text, fontSize: 13)),
          backgroundColor: p.field,
          side: BorderSide(color: p.softBorder),
          onPressed: onTap,
        );
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFB300).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFFFB300).withValues(alpha: 0.55)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.wifi_off_rounded, color: Color(0xFFFFB300), size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(title,
                    style: TextStyle(
                        color: p.text, fontSize: 15, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(body, style: TextStyle(color: p.textMuted, fontSize: 13, height: 1.4)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (!_permOk)
                chip(
                  _permForever
                      ? s.t('Open app settings', 'ऐप सेटिंग खोलें')
                      : s.t('Allow', 'अनुमति दें'),
                  Icons.verified_user_outlined,
                  _grant,
                ),
              if (!_wifiOn)
                chip(s.t('Turn on Wi-Fi', 'Wi-Fi चालू करें'), Icons.wifi_rounded,
                    () => PlatformBridge.openSettings('wifi_panel')),
              chip(s.t('Check again', 'फिर जाँचें'), Icons.refresh_rounded, _check),
            ],
          ),
        ],
      ),
    );
  }
}
