import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'demo_screen.dart';
import 'gallery_scan_screen.dart';
import 'history_screen.dart';
import 'manual_input_screen.dart';
import 'scan_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const String route = '/';

  bool get _isInsecureContext {
    if (!kIsWeb) return false;
    final uri = Uri.base;
    final isLocalhost =
        uri.host == 'localhost' || uri.host == '127.0.0.1' || uri.host == '::1';
    return uri.scheme != 'https' && !isLocalhost;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [scheme.primaryContainer, scheme.surface],
            stops: const [0.0, 0.55],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: ListView(
                padding: const EdgeInsets.all(24),
                shrinkWrap: true,
                children: [
                  Icon(
                    Icons.receipt_long,
                    size: 64,
                    color: scheme.primary,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '電子發票掃描器',
                    textAlign: TextAlign.center,
                    style: textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'PWA 雙機測試版 · 台灣紙本電子發票雙 QR Code',
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 2),
                  FutureBuilder<PackageInfo>(
                    future: PackageInfo.fromPlatform(),
                    builder: (context, snapshot) {
                      final version = snapshot.data?.version;
                      if (version == null) return const SizedBox.shrink();
                      return Text(
                        'v$version',
                        textAlign: TextAlign.center,
                        style: textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 28),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      textStyle: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    icon: const Icon(Icons.photo_camera),
                    label: const Text('掃描發票'),
                    onPressed: () =>
                        Navigator.of(context).pushNamed(ScanScreen.route),
                  ),
                  const SizedBox(height: 16),
                  _MenuTile(
                    icon: Icons.history,
                    title: '掃描紀錄',
                    subtitle: '已解析的發票會自動存入本機',
                    onTap: () =>
                        Navigator.of(context).pushNamed(HistoryScreen.route),
                  ),
                  _MenuTile(
                    icon: Icons.qr_code_2,
                    title: '雙機示範模式',
                    subtitle: '本機顯示示範發票 QR Code，另一台裝置掃描',
                    onTap: () =>
                        Navigator.of(context).pushNamed(DemoScreen.route),
                  ),
                  _MenuTile(
                    icon: Icons.photo_library_rounded,
                    title: '從相簿掃描',
                    subtitle: '選取發票照片解碼 QR Code（不需相機權限）',
                    onTap: () =>
                        Navigator.of(context).pushNamed(GalleryScanScreen.route),
                  ),
                  _MenuTile(
                    icon: Icons.keyboard_alt_outlined,
                    title: '手動輸入解析',
                    subtitle: '貼上左右碼字串測試解析邏輯（免相機）',
                    onTap: () => Navigator.of(context)
                        .pushNamed(ManualInputScreen.route),
                  ),
                  const SizedBox(height: 16),
                  if (_isInsecureContext)
                    _WarningCard(
                      icon: Icons.warning_amber_rounded,
                      color: scheme.errorContainer,
                      textColor: scheme.onErrorContainer,
                      text:
                          '目前非 HTTPS 環境（${Uri.base}），瀏覽器不允許使用相機。\n'
                          '請改用 GitHub Pages 網址：\nhttps://hung214.github.io/camara_QR/',
                    )
                  else if (kIsWeb)
                    _WarningCard(
                      icon: Icons.verified_user_outlined,
                      color: scheme.secondaryContainer,
                      textColor: scheme.onSecondaryContainer,
                      text: '目前網址：${Uri.base}\n'
                          'iOS：Safari 開啟後可「加入主畫面」變成 PWA。',
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(icon, color: scheme.primary, size: 28),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12.5)),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

class _WarningCard extends StatelessWidget {
  const _WarningCard({
    required this.icon,
    required this.color,
    required this.textColor,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final Color textColor;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: textColor, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 13, color: textColor, height: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}
