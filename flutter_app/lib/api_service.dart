import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'models/models.dart';

class ApiException implements Exception {
  const ApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ApiService {
  ApiService({String? initialBaseUrl})
      : _baseUrl = initialBaseUrl ?? _defaultApiUrl;

  static const _defaultApiUrl = String.fromEnvironment(
    'MIBOLETA_API_URL',
    defaultValue: 'http://127.0.0.1:8000/api.php',
  );

  String _baseUrl;
  String get baseUrl => _baseUrl;

  void updateBaseUrl(String url) {
    final trimmed = url.trim();
    if (trimmed.isNotEmpty) {
      _baseUrl = trimmed;
    }
  }

  final HttpClient _client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 10);
  final Map<String, String> _cookies = {};

  Future<void> checkHealth() async {
    await _request('GET', 'health');
  }

  Future<UserSession> login(String dni, String password) async {
    final response = await _request(
      'POST',
      'login',
      body: {'dni': dni.trim(), 'password': password},
    );
    final data = response['data'];
    if (data is! Map<String, dynamic> ||
        data['user'] is! Map<String, dynamic>) {
      throw const ApiException('La respuesta del servidor no es válida.');
    }
    return UserSession.fromJson(data['user'] as Map<String, dynamic>);
  }

  Future<void> logout() async {
    try {
      await _request('POST', 'logout', body: const {});
    } finally {
      _cookies.clear();
    }
  }

  Future<DashboardData> getDashboard() async {
    final response = await _request('GET', 'dashboard');
    final data = response['data'];
    if (data is! Map<String, dynamic>) {
      throw const ApiException('La respuesta del servidor no es válida.');
    }
    return DashboardData.fromJson(data);
  }

  Future<List<BoletaItem>> getBoletas({
    int? anno,
    int? mes,
    String? dni,
    bool scopeAll = false,
  }) async {
    final params = <String, String>{};
    if (anno != null) params['anno'] = anno.toString();
    if (mes != null) params['mes'] = mes.toString();
    if (dni != null && dni.trim().isNotEmpty) params['dni'] = dni.trim();
    if (scopeAll) params['scope'] = 'all';

    final response = await _request('GET', 'boletas', queryParams: params);
    final data = response['data'];
    if (data is! Map<String, dynamic> || data['boletas'] is! List) {
      throw const ApiException('La respuesta del servidor no es válida.');
    }
    return (data['boletas'] as List)
        .whereType<Map<String, dynamic>>()
        .map(BoletaItem.fromJson)
        .toList(growable: false);
  }

  Future<Uint8List> downloadBoletaPdf(int id) async {
    try {
      final endpoint = _buildEndpoint('boleta', {'id': id.toString()});
      final request = await _client.getUrl(endpoint);
      _applyCookies(request);
      final response = await request.close().timeout(
            const Duration(seconds: 25),
          );
      _captureCookies(response);

      final chunks = <int>[];
      await for (final chunk in response) {
        chunks.addAll(chunk);
      }
      final bytes = Uint8List.fromList(chunks);
      final contentType = response.headers.contentType?.mimeType ?? '';
      if (response.statusCode >= 200 &&
          response.statusCode < 300 &&
          contentType == 'application/pdf') {
        return bytes;
      }

      final text = utf8.decode(bytes, allowMalformed: true);
      try {
        final decoded = jsonDecode(text);
        if (decoded is Map<String, dynamic> && decoded['message'] is String) {
          throw ApiException(decoded['message'] as String);
        }
      } on FormatException {
        // Ignore non-JSON error body and throw generic message below.
      }
      throw const ApiException('No se pudo descargar el PDF de la boleta.');
    } on IOException {
      throw const ApiException(
        'No se pudo conectar con el servidor. Verifica la dirección de la API.',
      );
    } on TimeoutException {
      throw const ApiException('El servidor tardó demasiado en responder.');
    }
  }

  Future<List<EmpleadoItem>> getEmpleados({String query = ''}) async {
    final response = await _request(
      'GET',
      'empleados',
      queryParams: query.trim().isEmpty ? null : {'q': query.trim()},
    );
    final data = response['data'];
    if (data is! Map<String, dynamic> || data['empleados'] is! List) {
      throw const ApiException('La respuesta del servidor no es válida.');
    }
    return (data['empleados'] as List)
        .whereType<Map<String, dynamic>>()
        .map(EmpleadoItem.fromJson)
        .toList(growable: false);
  }

  Future<void> saveEmpleado({
    int? id,
    required String nombre,
    required String apepat,
    required String apemat,
    required String dni,
    required String movil,
    required String email,
    required String estatus,
    required String direccion,
    required String cargo,
    required String modalidad,
    required String regimen,
    required String fechanacimiento,
  }) async {
    await _request(
      'POST',
      'empleado_save',
      body: {
        if (id != null) 'id': id,
        'nombre': nombre,
        'apepat': apepat,
        'apemat': apemat,
        'dni': dni,
        'movil': movil,
        'email': email,
        'estatus': estatus,
        'direccion': direccion,
        'cargo': cargo,
        'modalidad': modalidad,
        'regimen': regimen,
        'fechanacimiento': fechanacimiento,
      },
    );
  }

  Future<void> deleteEmpleado(int id) async {
    await _request('POST', 'empleado_delete', body: {'id': id});
  }

  Future<({List<UsuarioItem> usuarios, List<AreaItem> areas})> getUsuarios({
    String query = '',
  }) async {
    final response = await _request(
      'GET',
      'usuarios',
      queryParams: query.trim().isEmpty ? null : {'q': query.trim()},
    );
    final data = response['data'];
    if (data is! Map<String, dynamic> || data['usuarios'] is! List) {
      throw const ApiException('La respuesta del servidor no es válida.');
    }
    final usuarios = (data['usuarios'] as List)
        .whereType<Map<String, dynamic>>()
        .map(UsuarioItem.fromJson)
        .toList(growable: false);
    final areas = (data['areas'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(AreaItem.fromJson)
        .toList(growable: false);
    return (usuarios: usuarios, areas: areas);
  }

  Future<void> saveUsuario({
    int? id,
    required String dni,
    required String password,
    int? empleadoId,
    int? areaId,
    required String rol,
    required String estatus,
    required UserPermissions permissions,
  }) async {
    await _request(
      'POST',
      'usuario_save',
      body: {
        if (id != null) 'id': id,
        'dni': dni,
        'password': password,
        'empleado_id': empleadoId,
        'area_id': areaId,
        'rol': rol,
        'estatus': estatus,
        'permissions': permissions.toJson(),
      },
    );
  }

  Future<void> deleteUsuario(int id) async {
    await _request('POST', 'usuario_delete', body: {'id': id});
  }

  Future<List<PeriodoItem>> getPeriodos() async {
    final response = await _request('GET', 'periodos');
    final data = response['data'];
    if (data is! Map<String, dynamic> || data['periodos'] is! List) {
      throw const ApiException('La respuesta del servidor no es válida.');
    }
    return (data['periodos'] as List)
        .whereType<Map<String, dynamic>>()
        .map(PeriodoItem.fromJson)
        .toList(growable: false);
  }

  Future<void> createPeriodo({
    required int anno,
    required int mes,
    required String nombremes,
  }) async {
    await _request(
      'POST',
      'periodo_create',
      body: {
        'anno': anno,
        'mes': mes,
        'nombremes': nombremes,
      },
    );
  }

  Future<ProfileData> getProfile() async {
    final response = await _request('GET', 'profile');
    final data = response['data'];
    if (data is! Map<String, dynamic>) {
      throw const ApiException('La respuesta del servidor no es válida.');
    }
    return ProfileData.fromJson(data);
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _request(
      'POST',
      'change_password',
      body: {
        'current_password': currentPassword,
        'new_password': newPassword,
      },
    );
  }

  Uri _buildEndpoint(String action, [Map<String, String>? queryParams]) {
    final parsed = Uri.parse(_baseUrl);
    final merged = <String, String>{
      ...parsed.queryParameters,
      'action': action,
      if (queryParams != null) ...queryParams,
    };
    return parsed.replace(queryParameters: merged);
  }

  void _applyCookies(HttpClientRequest request) {
    if (_cookies.isNotEmpty) {
      request.headers.set(
        HttpHeaders.cookieHeader,
        _cookies.entries
            .map((entry) => '${entry.key}=${entry.value}')
            .join('; '),
      );
    }
  }

  void _captureCookies(HttpClientResponse response) {
    for (final cookie in response.cookies) {
      if (cookie.value.isEmpty) {
        _cookies.remove(cookie.name);
      } else {
        _cookies[cookie.name] = cookie.value;
      }
    }
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String action, {
    Map<String, String>? queryParams,
    Map<String, dynamic>? body,
  }) async {
    try {
      final endpoint = _buildEndpoint(action, queryParams);
      final request = method == 'GET'
          ? await _client.getUrl(endpoint)
          : await _client.postUrl(endpoint);
      _applyCookies(request);
      if (body != null) {
        request.headers.contentType = ContentType.json;
        request.write(jsonEncode(body));
      }

      final response = await request.close().timeout(
            const Duration(seconds: 20),
          );
      _captureCookies(response);

      final responseText = await utf8.decoder.bind(response).join();
      final decoded = jsonDecode(responseText);
      if (decoded is! Map<String, dynamic>) {
        throw const ApiException('La respuesta del servidor no es válida.');
      }
      if (response.statusCode < 200 ||
          response.statusCode >= 300 ||
          decoded['success'] != true) {
        final message = decoded['message'];
        throw ApiException(
          message is String ? message : 'No se pudo completar la solicitud.',
        );
      }
      return decoded;
    } on IOException {
      throw const ApiException(
        'No se pudo conectar con el servidor. Verifica la dirección de la API.',
      );
    } on TimeoutException {
      throw const ApiException('El servidor tardó demasiado en responder.');
    } on FormatException {
      throw const ApiException('El servidor devolvió una respuesta no válida.');
    }
  }

  void close() {
    _client.close();
  }
}
