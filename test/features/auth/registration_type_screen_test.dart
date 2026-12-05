import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shoppro/features/auth/presentation/pages/registration_type_screen.dart';
import 'package:shoppro/routes/app_routes.dart';

void main() {
  testWidgets('registration choice offers client and seller paths', (
    tester,
  ) async {
    String? selectedRoute;

    await tester.pumpWidget(
      MaterialApp(
        home: const RegistrationTypeScreen(),
        onGenerateRoute: (settings) {
          selectedRoute = settings.name;
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => const Scaffold(body: Text('Registration form')),
          );
        },
      ),
    );

    expect(find.text('Je suis client'), findsOneWidget);
    expect(find.text('Je suis vendeur'), findsOneWidget);

    await tester.tap(find.text('Créer mon compte client'));
    await tester.pumpAndSettle();
    expect(selectedRoute, AppRoutes.registerClient);

    Navigator.of(tester.element(find.text('Registration form'))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Créer ma boutique'));
    await tester.pumpAndSettle();
    expect(selectedRoute, AppRoutes.registerSeller);
  });
}
