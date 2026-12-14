import 'dart:io';

import 'package:flutter/material.dart';
import 'package:niemyetdientu/screens/danh_muc_thu_tuc.dart';
import 'package:niemyetdientu/service/page_audio_controller.dart';
import 'package:niemyetdientu/utils/idle_manager.dart';

/// ✅ Bypass SSL cho server nội bộ/self-signed
class MyHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return super.createHttpClient(context)
      ..badCertificateCallback = (X509Certificate cert, String host, int port) {
        return true;
      };
  }
}

void main() {
  /// ✅ enable bypass SSL
  HttpOverrides.global = MyHttpOverrides();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,

      /// 🔥 reset timer toàn app
      onPointerDown: (_) => IdleManager.reset(),
      onPointerMove: (_) => IdleManager.reset(),

      child: MaterialApp(
        navigatorKey: IdleManager.navigatorKey,
        navigatorObservers: [pageAudioRouteObserver],
        debugShowCheckedModeBanner: false,

        theme: ThemeData(primarySwatch: Colors.deepPurple),

        builder: (context, child) {
          final isTV = MediaQuery.of(context).size.width >= 1200;

          return SafeArea(
            child: Column(
              children: [
                Material(
                  color: Theme.of(context).colorScheme.primary,
                  child: SizedBox(
                    width: double.infinity,
                    height: isTV ? 85 : 70,
                    child: Center(
                      child: Text(
                        'Hệ Thống Niêm Yết Điện Tử',
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: isTV ? 48 : 40,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(child: child ?? const SizedBox.shrink()),
              ],
            ),
          );
        },

        home: const DanhMucThuTucPage(),
      ),
    );
  }
}
