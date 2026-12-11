import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/update_service.dart';
import 'app_theme.dart';

/// Tells the user a newer release is on GitHub, once per start.
Future<void> showUpdateDialog(AppRelease r) => Get.dialog(
      AlertDialog(
        icon: Icon(Icons.system_update_rounded, size: 36, color: Snes.lavender),
        title: Text('update_title'.tr),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Text('update_body'.trParams({'version': r.version})),
        ),
        actions: [
          TextButton(onPressed: Get.back, child: Text('update_later'.tr)),
          FilledButton.icon(
            autofocus: true,
            onPressed: () {
              Get.back();
              launchUrl(Uri.parse(r.apkUrl ?? r.url), mode: LaunchMode.externalApplication);
            },
            icon: const Icon(Icons.download_rounded),
            label: Text('update_download'.tr),
          ),
        ],
      ),
    );
