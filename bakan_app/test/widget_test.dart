import 'package:bakan_app/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Bakan App starts at Auth Screen', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    // Wrap in ProviderScope for Riverpod
    await tester.pumpWidget(const ProviderScope(child: BakanApp()));
    await tester.pumpAndSettle(); // Wait for navigation

    // Verify that we are on the AuthScreen
    expect(find.text('Bakan'), findsOneWidget); // App Title
    expect(find.text('Compra y vende con seguridad total.'), findsOneWidget); // Subtitle
    expect(find.text('Iniciar Sesión'), findsOneWidget); // Login Button
  });
}
