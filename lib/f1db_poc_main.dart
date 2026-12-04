import 'package:material_ui/material_ui.dart';

import 'pages/f1db_poc_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const F1dbPocApp());
}

class F1dbPocApp extends StatelessWidget {
  const F1dbPocApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Apex Radio F1DB POC',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: const F1dbPocPage(),
    );
  }
}
