import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'controllers/app_controller.dart';
import 'theme.dart';
import 'views/app_view.dart';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();

  // Duplo clique em um .svg no Explorer (com a associacao instalada)
  // chega aqui como argumento: abre direto no visualizador.
  String? initialFile;
  for (final a in args) {
    if (a.toLowerCase().endsWith('.svg') && File(a).existsSync()) {
      initialFile = a;
      break;
    }
  }

  Get.put(AppController(prefs: prefs, initialFile: initialFile));
  runApp(const SvgViewerApp());
}

class SvgViewerApp extends StatelessWidget {
  const SvgViewerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'SvgViewer',
      debugShowCheckedModeBanner: false,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: Get.find<AppController>().isDark.value
          ? ThemeMode.dark
          : ThemeMode.light,
      home: const AppView(),
    );
  }
}
