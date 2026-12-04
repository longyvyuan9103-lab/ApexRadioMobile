import 'package:apex_radio/app.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_services.dart';

Future<void> pumpApp(
  WidgetTester tester, {
  FakeRaceRepository? repository,
  FakeRaceRepository? raceRepository,
  FakeNewsRepository? newsRepository,
  FakeMediaPicker? mediaPicker,
}) async {
  await tester.pumpWidget(
    ApexRadioApp(
      raceRepository: raceRepository ?? repository ?? FakeRaceRepository(),
      newsRepository: newsRepository ?? FakeNewsRepository(),
      newsTranslator: FakeNewsTranslator(),
      mediaPicker: mediaPicker ?? FakeMediaPicker(),
      showBrandSplash: false,
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}
