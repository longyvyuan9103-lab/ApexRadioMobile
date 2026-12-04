import 'package:apex_radio/app.dart';
import 'package:material_ui/material_ui.dart';

import 'widgets/race_time.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  initializeRaceTimeZones();
  runApp(const ApexRadioApp());
}
