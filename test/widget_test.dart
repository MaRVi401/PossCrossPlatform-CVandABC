import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:pos_app/app/di/injection.dart' as di;
import 'package:pos_app/features/auth/presentation/screens/login_screen.dart';
import 'package:pos_app/main.dart';

void main() {
  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await di.sl.reset();
    SharedPreferences.setMockInitialValues({});
    await di.initInjections();
  });

  testWidgets('POS App renders LoginScreen when unauthenticated', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.byType(LoginScreen), findsOneWidget);
  });
}