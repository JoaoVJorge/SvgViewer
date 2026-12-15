import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'controllers/app_controller.dart';
import 'services/single_instance.dart';
import 'theme.dart';
import 'views/app_view.dart';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();

  // Duplo clique em um .svg no Explorer (com a associacao instalada)
  // chega aqui como argumento: abre direto no visualizador.
  String? initialFile;
  for (final a in args) {
    if (a.toLowerCase().endsWith('.svg') && File(a).existsSync()) {
      initialFile = a;
      break;
    }
  }

  // Uma unica janela: se ja ha uma instancia aberta, entrega o arquivo a ela
  // e encerra. Se a porta esta ocupada e ninguem responde, segue normalmente.
  final instance = await SingleInstance.tryClaim();
  if (instance == null && await SingleInstance.forward(initialFile)) {
    exit(0);
  }

  final prefs = await SharedPreferences.getInstance();
  final controller = Get.put(
    AppController(prefs: prefs, initialFile: initialFile),
  );
  instance?.listen(controller.onExternalOpen);

  runApp(const SvgViewerApp());
}

class SvgViewerApp extends StatelessWidget {
  const SvgViewerApp({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Get.find<AppController>().isDark.value;
    return GetMaterialApp(
      title: 'SvgViewer',
      debugShowCheckedModeBanner: false,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      home: const AppView(),
    );
  }
}
