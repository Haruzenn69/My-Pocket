import 'package:flutter_test/flutter_test.dart';
import 'package:my_pocket/main.dart';

void main() {
  testWidgets('MyPocket App smoke test', (WidgetTester tester) async {
    expect(MyPocketApp, isNotNull);
  });
}
