import 'package:android_tool/page/main/main_page.dart';
import 'package:android_tool/theme/app_theme.dart';
import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AndroidADBTool',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: const MainPage(),
    );
  }
}
