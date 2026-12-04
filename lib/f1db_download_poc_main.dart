import 'package:material_ui/material_ui.dart';

import 'pages/f1db_download_poc_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const F1dbDownloadPocApp());
}

class F1dbDownloadPocApp extends StatelessWidget {
  const F1dbDownloadPocApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Apex Radio F1DB Download POC',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: const F1dbDownloadPocPage(),
    );
  }
}
