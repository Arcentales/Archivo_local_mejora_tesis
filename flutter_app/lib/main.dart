import 'package:flutter/material.dart';

import 'api_service.dart';
import 'screens/app_shell.dart';
import 'theme.dart';

void main() {
  runApp(const ConsultaApp());
}

class ConsultaApp extends StatefulWidget {
  const ConsultaApp({super.key, this.api});

  final ApiService? api;

  @override
  State<ConsultaApp> createState() => _ConsultaAppState();
}

class _ConsultaAppState extends State<ConsultaApp> {
  late final ApiService _api;
  late final bool _ownsApi;

  @override
  void initState() {
    super.initState();
    _ownsApi = widget.api == null;
    _api = widget.api ?? ApiService();
  }

  @override
  void dispose() {
    if (_ownsApi) _api.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ConsultaApp',
      debugShowCheckedModeBanner: false,
      theme: ConsultaTheme.build(),
      home: LoginPage(api: _api),
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, required this.api});

  final ApiService api;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _dniController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isSubmitting = false;

  ApiService get _api => widget.api;

  @override
  void dispose() {
    _dniController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting || !_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);

    try {
      final user = await _api.login(
        _dniController.text,
        _passwordController.text,
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => AppShell(api: _api, user: user),
        ),
      );
    } on ApiException catch (exception) {
      if (!mounted) return;
      showAppMessage(context, exception.message, isError: true);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _configureServer() async {
    final controller = TextEditingController(text: _api.baseUrl);
    String? testStatus;
    bool testing = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> testConnection() async {
              setDialogState(() {
                testing = true;
                testStatus = null;
              });
              _api.updateBaseUrl(controller.text);
              try {
                await _api.checkHealth();
                setDialogState(() {
                  testing = false;
                  testStatus = 'Conexión exitosa con la base de datos.';
                });
              } on ApiException catch (e) {
                setDialogState(() {
                  testing = false;
                  testStatus = e.message;
                });
              }
            }

            return AlertDialog(
              title: const Text('Servidor API'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: controller,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
                      labelText: 'URL de api.php',
                      hintText: 'http://10.0.2.2:8000/api.php',
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      ActionChip(
                        label: const Text('Emulador (10.0.2.2)'),
                        onPressed: () {
                          controller.text = 'http://10.0.2.2:8000/api.php';
                        },
                      ),
                      ActionChip(
                        label: const Text('USB (127.0.0.1)'),
                        onPressed: () {
                          controller.text = 'http://127.0.0.1:8000/api.php';
                        },
                      ),
                    ],
                  ),
                  if (testStatus != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      testStatus!,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: testStatus!.startsWith('Conexión exitosa')
                            ? ConsultaTheme.teal
                            : ConsultaTheme.danger,
                      ),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: testing ? null : testConnection,
                  child: Text(testing ? 'Probando...' : 'Probar'),
                ),
                FilledButton(
                  onPressed: () {
                    _api.updateBaseUrl(controller.text);
                    Navigator.pop(dialogContext);
                    setState(() {});
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: ConsultaTheme.navy,
                  ),
                  child: const Text('Guardar'),
                ),
              ],
            );
          },
        );
      },
    );
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Container(
            height: 280,
            decoration: const BoxDecoration(
              gradient: ConsultaTheme.headerGradient,
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(36),
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight > 52
                              ? constraints.maxHeight - 52
                              : 0,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildBrand(),
                            const SizedBox(height: 28),
                            _buildHeading(),
                            const SizedBox(height: 26),
                            _buildLoginCard(),
                            const SizedBox(height: 18),
                            Center(
                              child: OutlinedButton.icon(
                                onPressed: _configureServer,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: ConsultaTheme.navy,
                                  backgroundColor: Colors.white,
                                  side: const BorderSide(
                                    color: ConsultaTheme.cardBorder,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(24),
                                  ),
                                ),
                                icon: const Icon(Icons.dns_outlined, size: 17),
                                label: Text(
                                  'Servidor: ${Uri.tryParse(_api.baseUrl)?.host ?? _api.baseUrl}',
                                  style: const TextStyle(fontSize: 12.5),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBrand() {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
          ),
          child: const Icon(
            Icons.manage_search_rounded,
            color: Colors.white,
            size: 27,
          ),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Text(
            'ConsultaApp',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.3,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Text(
            'Portal Móvil',
            style: TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeading() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Hola de nuevo',
          style: TextStyle(
            color: Colors.white,
            fontSize: 31,
            fontWeight: FontWeight.w800,
            height: 1.15,
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Ingresa tus datos para consultar y descargar tus boletas.',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.88),
            fontSize: 14.5,
            height: 1.45,
          ),
        ),
      ],
    );
  }

  Widget _buildLoginCard() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: ConsultaTheme.cardBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1416325B),
            blurRadius: 28,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Iniciar sesión',
              style: TextStyle(
                color: ConsultaTheme.ink,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Usa tus credenciales de acceso.',
              style: TextStyle(color: ConsultaTheme.muted, fontSize: 13),
            ),
            const SizedBox(height: 22),
            const Text(
              'DNI',
              style: TextStyle(
                color: ConsultaTheme.ink,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _dniController,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              maxLength: 8,
              decoration: const InputDecoration(
                hintText: 'Escribe tu número de DNI',
                prefixIcon: Icon(Icons.badge_outlined),
                counterText: '',
              ),
              validator: (value) {
                final dni = value?.trim() ?? '';
                if (dni.isEmpty) return 'Ingresa tu DNI.';
                if (!RegExp(r'^\d{8}$').hasMatch(dni)) {
                  return 'El DNI debe tener 8 dígitos.';
                }
                return null;
              },
            ),
            const SizedBox(height: 18),
            const Text(
              'Contraseña',
              style: TextStyle(
                color: ConsultaTheme.ink,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                hintText: 'Escribe tu contraseña',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  tooltip: _obscurePassword
                      ? 'Mostrar contraseña'
                      : 'Ocultar contraseña',
                  onPressed: () {
                    setState(() => _obscurePassword = !_obscurePassword);
                  },
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Ingresa tu contraseña.';
                }
                return null;
              },
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 54,
              child: FilledButton(
                onPressed: _isSubmitting ? null : _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: ConsultaTheme.blue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: _isSubmitting
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('Ingresar'),
                          SizedBox(width: 9),
                          Icon(Icons.arrow_forward_rounded, size: 19),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
