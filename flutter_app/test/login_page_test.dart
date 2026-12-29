import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miboleta_flutter/api_service.dart';
import 'package:miboleta_flutter/main.dart';
import 'package:miboleta_flutter/models/models.dart';

class _FakeApiService extends ApiService {
  _FakeApiService() : super(initialBaseUrl: 'http://10.0.2.2:8000/api.php');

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
        boletas: 2772,
        areas: 38,
        misBoletas: 1,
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

  @override
  Future<List<BoletaItem>> getBoletas({
    int? anno,
    int? mes,
    String? dni,
    bool scopeAll = false,
  }) async {
    return const [
      BoletaItem(
        id: 5815,
        numeroDni: '62814906',
        anno: 2026,
        mes: 4,
        rutaArchivo: 'BOLETAS_ABRIL_2026',
        archivo: '62814906.pdf',
        codigoVerificacion: 'JUA2026',
        visualizacion: '0000-00-00 00:00:00',
        direccionIp: '',
      ),
    ];
  }
}

void main() {
  testWidgets('login shows ConsultaApp branding and validates inputs',
      (tester) async {
    await tester.pumpWidget(ConsultaApp(api: _FakeApiService()));

    expect(find.text('ConsultaApp'), findsOneWidget);
    expect(find.text('Servidor: 10.0.2.2'), findsOneWidget);

    await tester.tap(find.text('Ingresar'));
    await tester.pumpAndSettle();

    expect(find.text('Ingresa tu DNI.'), findsOneWidget);
    expect(find.text('Ingresa tu contraseña.'), findsOneWidget);
  });

  testWidgets('password visibility can be toggled', (tester) async {
    await tester.pumpWidget(ConsultaApp(api: _FakeApiService()));

    final passwordField = find.byType(TextField).last;
    expect(tester.widget<TextField>(passwordField).obscureText, isTrue);

    await tester.tap(find.byTooltip('Mostrar contraseña'));
    await tester.pump();

    expect(tester.widget<TextField>(passwordField).obscureText, isFalse);
  });

  testWidgets('valid login shows reorganized tabs including Perfil and Boletas',
      (tester) async {
    await tester.pumpWidget(ConsultaApp(api: _FakeApiService()));

    await tester.enterText(find.byType(TextFormField).first, '62814906');
    await tester.enterText(find.byType(TextFormField).last, '123456');
    await tester.tap(find.text('Ingresar'));
    await tester.pumpAndSettle();

    expect(find.text('Resumen del sistema'), findsOneWidget);
    expect(find.text('Boletas'), findsOneWidget);
    expect(find.text('Gestión'), findsOneWidget);
    expect(find.text('Perfil'), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('ABRIL 2026'), findsOneWidget);

    // Navigate to Boletas tab and verify boleta item and download button.
    await tester.tap(find.text('Boletas'));
    await tester.pumpAndSettle();
    expect(find.text('Abril 2026'), findsOneWidget);
    expect(find.byTooltip('Descargar PDF'), findsOneWidget);
  });
}
