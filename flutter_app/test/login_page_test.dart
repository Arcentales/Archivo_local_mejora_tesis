import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miboleta_flutter/api_service.dart';
import 'package:miboleta_flutter/main.dart';
import 'package:miboleta_flutter/models/models.dart';

class _FakeApiService extends ApiService {
  _FakeApiService() : super(initialBaseUrl: 'http://localhost/api.php');

  @override
  Future<UserSession> login(String dni, String password) async {
    if (dni.trim() == '62814906' && password == '123456') {
      return const UserSession(
        id: 253,
        dni: '62814906',
        rol: 'Usuario',
        permissions: UserPermissions(
          empleados: true,
          usuarios: true,
          cargarBoletas: true,
          consultarBoletas: true,
          verBoletas: true,
        ),
      );
    }
    throw const ApiException('DNI o contraseña incorrectos.');
  }

  @override
  Future<DashboardData> getDashboard() async {
    return const DashboardData(
      user: UserSession(
        id: 253,
        dni: '62814906',
        rol: 'Usuario',
        permissions: UserPermissions(
          empleados: true,
          usuarios: true,
          cargarBoletas: true,
          consultarBoletas: true,
          verBoletas: true,
        ),
      ),
      stats: DashboardStats(
        empleados: 254,
        usuariosActivos: 250,
        boletas: 2770,
        areas: 38,
        misBoletas: 0,
      ),
      periodos: [
        PeriodoItem(
          id: 10,
          anno: 2026,
          mes: 4,
          nombremes: 'ABRIL',
          ruta: 'BOLETAS_ABRIL_2026',
          archivo: '2026_04.pdf',
          estado: 'ACTIVO',
          estadoProceso: 'CERRADO',
        ),
      ],
    );
  }
}

void main() {
  testWidgets('login form validates credentials before submission',
      (tester) async {
    await tester.pumpWidget(MiBoletaApp(api: _FakeApiService()));

    await tester.tap(find.text('Ingresar'));
    await tester.pumpAndSettle();

    expect(find.text('Ingresa tu DNI.'), findsOneWidget);
    expect(find.text('Ingresa tu contraseña.'), findsOneWidget);
  });

  testWidgets('password visibility can be toggled', (tester) async {
    await tester.pumpWidget(MiBoletaApp(api: _FakeApiService()));

    final passwordField = find.byType(TextField).last;
    expect(tester.widget<TextField>(passwordField).obscureText, isTrue);

    await tester.tap(find.byTooltip('Mostrar contraseña'));
    await tester.pump();

    expect(tester.widget<TextField>(passwordField).obscureText, isFalse);
  });

  testWidgets('valid login navigates to dashboard shell', (tester) async {
    await tester.pumpWidget(MiBoletaApp(api: _FakeApiService()));

    await tester.enterText(find.byType(TextFormField).first, '62814906');
    await tester.enterText(find.byType(TextFormField).last, '123456');
    await tester.tap(find.text('Ingresar'));
    await tester.pumpAndSettle();

    expect(find.text('Resumen del sistema'), findsOneWidget);
    expect(find.text('Boletas'), findsOneWidget);
    expect(find.text('Empleados'), findsAtLeastNWidgets(1));
    expect(find.text('Usuarios'), findsAtLeastNWidgets(1));
    expect(find.text('Periodos'), findsAtLeastNWidgets(1));

    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('ABRIL 2026'), findsOneWidget);
  });
}
