import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('probe asset', (tester) async {
    try {
      final s = await rootBundle.loadString('assets/circuits/monaco.json');
      // ignore: avoid_print
      print('ASSET_OK length=' + s.length.toString());
    } catch (e) {
      // ignore: avoid_print
      print('ASSET_FAIL ' + e.toString());
    }
  });
}
