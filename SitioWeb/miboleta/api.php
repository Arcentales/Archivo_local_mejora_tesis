<?php

define('API_REQUEST', true);
header('Content-Type: application/json; charset=utf-8');
header('Cache-Control: no-store');
header('X-Content-Type-Options: nosniff');

function api_response(int $status, array $payload): void
{
  http_response_code($status);
  echo json_encode($payload, JSON_UNESCAPED_UNICODE | JSON_INVALID_UTF8_SUBSTITUTE);
  exit;
}

function api_database_error(PDOException $exception): void
{
  error_log('MiBoleta API database request failed: '.$exception->getMessage());
  api_response(500, ['success' => false, 'message' => 'No se pudo completar la consulta.']);
}

$allowedOrigin = getenv('MIBOLETA_ALLOWED_ORIGIN');
$origin = $_SERVER['HTTP_ORIGIN'] ?? '';
if ($allowedOrigin !== false && $allowedOrigin !== '' && $origin === $allowedOrigin) {
  header('Access-Control-Allow-Origin: '.$allowedOrigin);
  header('Access-Control-Allow-Credentials: true');
  header('Access-Control-Allow-Headers: Content-Type');
  header('Access-Control-Allow-Methods: GET, POST, OPTIONS');
  header('Vary: Origin');
}

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
  if ($allowedOrigin === false || $allowedOrigin === '' || $origin !== $allowedOrigin) {
    api_response(403, ['success' => false, 'message' => 'Origen no permitido.']);
  }
  http_response_code(204);
  exit;
}

try {
  require 'config.php';
  require 'auth.php';
} catch (PDOException $exception) {
  error_log('MiBoleta API database connection failed: '.$exception->getMessage());
  api_response(503, ['success' => false, 'message' => 'No se pudo conectar con la base de datos.']);
}

function api_read_json(): array
{
  $contentType = strtolower(trim(explode(';', $_SERVER['CONTENT_TYPE'] ?? '')[0]));
  if ($contentType !== 'application/json') {
    api_response(415, ['success' => false, 'message' => 'Envía el contenido como application/json.']);
  }

  try {
    $body = json_decode(file_get_contents('php://input'), true, 512, JSON_THROW_ON_ERROR);
  } catch (JsonException) {
    api_response(400, ['success' => false, 'message' => 'El JSON enviado no es válido.']);
  }

  if (!is_array($body)) {
    api_response(400, ['success' => false, 'message' => 'El cuerpo de la solicitud no es válido.']);
  }

  return $body;
}

function api_public_user(array $user): array
{
  return [
    'id' => (int)$user['usu_id'],
    'dni' => (string)$user['usu_usuario'],
    'rol' => (string)$user['usu_rol'],
    'empleado_id' => isset($user['empleado_id']) ? (int)$user['empleado_id'] : null,
    'area_id' => isset($user['area_id']) ? (int)$user['area_id'] : null,
    'permissions' => [
      'empleados' => !empty($user['menu_empleado']),
      'usuarios' => !empty($user['menu_usuario']),
      'cargar_boletas' => !empty($user['menu_cargar_boletas']),
      'consultar_boletas' => !empty($user['menu_consulta_boleta']),
      'ver_boletas' => !empty($user['menu_visualizar_boleta']),
    ],
  ];
}

function api_authenticated_user(): array
{
  $user = $_SESSION['u'] ?? null;
  if (!is_array($user)) {
    api_response(401, ['success' => false, 'message' => 'Inicia sesión para continuar.']);
  }
  return $user;
}

function api_is_admin(array $user): bool
{
  return in_array($user['usu_rol'] ?? '', ['Administrador', 'Jefe'], true)
    || !empty($user['menu_empleado']);
}

function api_require_permission(array $user, string $field, string $message): void
{
  if (empty($user[$field])) {
    api_response(403, ['success' => false, 'message' => $message]);
  }
}

$action = $_GET['action'] ?? '';
$method = $_SERVER['REQUEST_METHOD'];

if ($action === 'health' && $method === 'GET') {
  try {
    $pdo->query('SELECT 1');
  } catch (PDOException $exception) {
    error_log('MiBoleta API health check failed: '.$exception->getMessage());
    api_response(503, ['success' => false, 'message' => 'La base de datos no está disponible.']);
  }
  api_response(200, ['success' => true, 'data' => ['database' => 'connected']]);
}

if ($action === 'login' && $method === 'POST') {
  $body = api_read_json();
  $dni = trim((string)($body['dni'] ?? ''));
  $password = (string)($body['password'] ?? '');
  if ($dni === '' || $password === '') {
    api_response(400, ['success' => false, 'message' => 'DNI y contraseña son obligatorios.']);
  }

  try {
    $user = authenticate_user($pdo, $dni, $password);
  } catch (PDOException $exception) {
    api_database_error($exception);
  }
  if (!$user) {
    api_response(401, ['success' => false, 'message' => 'DNI o contraseña incorrectos.']);
  }

  session_regenerate_id(true);
  $_SESSION['u'] = $user;
  api_response(200, ['success' => true, 'data' => ['user' => api_public_user($user)]]);
}

if ($action === 'me' && $method === 'GET') {
  api_response(200, ['success' => true, 'data' => ['user' => api_public_user(api_authenticated_user())]]);
}

if ($action === 'dashboard' && $method === 'GET') {
  $user = api_authenticated_user();
  try {
    $stats = [
      'empleados' => (int)$pdo->query('SELECT COUNT(*) FROM empleado')->fetchColumn(),
      'usuarios_activos' => (int)$pdo->query("SELECT COUNT(*) FROM usuario WHERE usu_estatus='ACTIVO'")->fetchColumn(),
      'boletas' => (int)$pdo->query('SELECT COUNT(*) FROM boleta')->fetchColumn(),
      'areas' => (int)$pdo->query('SELECT COUNT(*) FROM area')->fetchColumn(),
      'mis_boletas' => 0,
    ];
    $ownStmt = $pdo->prepare('SELECT COUNT(*) FROM boleta WHERE numero_dni=?');
    $ownStmt->execute([$user['usu_usuario']]);
    $stats['mis_boletas'] = (int)$ownStmt->fetchColumn();

    $periodosStmt = $pdo->query(
      'SELECT id_periodo, anno, mes, nombremes, ruta, archivo, estado, estado_proceso
       FROM periodo
       ORDER BY anno DESC, mes DESC
       LIMIT 6'
    );
    $periodos = array_map(static function (array $p): array {
      return [
        'id' => (int)$p['id_periodo'],
        'anno' => (int)$p['anno'],
        'mes' => (int)$p['mes'],
        'nombremes' => (string)$p['nombremes'],
        'ruta' => (string)$p['ruta'],
        'archivo' => (string)$p['archivo'],
        'estado' => (string)$p['estado'],
        'estado_proceso' => (string)$p['estado_proceso'],
      ];
    }, $periodosStmt->fetchAll());
  } catch (PDOException $exception) {
    api_database_error($exception);
  }

  api_response(200, [
    'success' => true,
    'data' => [
      'user' => api_public_user($user),
      'stats' => $stats,
      'periodos' => $periodos,
    ],
  ]);
}

if ($action === 'boletas' && $method === 'GET') {
  $user = api_authenticated_user();
  api_require_permission($user, 'menu_consulta_boleta', 'No tienes permiso para consultar boletas.');

  $isAdmin = api_is_admin($user);
  $scopeAll = $isAdmin && (($_GET['scope'] ?? '') === 'all' || trim((string)($_GET['dni'] ?? '')) !== '');
  $anno = filter_var($_GET['anno'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1900, 'max_range' => 2100]]);
  $mes = filter_var($_GET['mes'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1, 'max_range' => 12]]);
  $dniFilter = trim((string)($_GET['dni'] ?? ''));

  $where = ['1=1'];
  $params = [];
  if (!$scopeAll) {
    $where[] = 'numero_dni=?';
    $params[] = $user['usu_usuario'];
  } elseif ($dniFilter !== '') {
    $where[] = 'numero_dni LIKE ?';
    $params[] = "%$dniFilter%";
  }
  if ($anno !== false && $anno !== null) {
    $where[] = 'anno=?';
    $params[] = $anno;
  }
  if ($mes !== false && $mes !== null) {
    $where[] = 'mes=?';
    $params[] = $mes;
  }

  try {
    $statement = $pdo->prepare(
      'SELECT id, numero_dni, anno, mes, ruta_archivo, archivo, codigo_verificacion, visualizacion, direccion_ip
      FROM boleta
      WHERE '.implode(' AND ', $where).'
      ORDER BY anno DESC, mes DESC, id DESC
      LIMIT 200'
    );
    $statement->execute($params);
    $boletas = array_map(static function (array $boleta): array {
      return [
        'id' => (int)$boleta['id'],
        'numero_dni' => (string)$boleta['numero_dni'],
        'anno' => (int)$boleta['anno'],
        'mes' => (int)$boleta['mes'],
        'ruta_archivo' => (string)$boleta['ruta_archivo'],
        'archivo' => (string)$boleta['archivo'],
        'codigo_verificacion' => (string)$boleta['codigo_verificacion'],
        'visualizacion' => (string)$boleta['visualizacion'],
        'direccion_ip' => (string)$boleta['direccion_ip'],
      ];
    }, $statement->fetchAll());
  } catch (PDOException $exception) {
    api_database_error($exception);
  }

  api_response(200, ['success' => true, 'data' => ['boletas' => $boletas, 'is_admin' => $isAdmin]]);
}

if ($action === 'boleta' && $method === 'GET') {
  $user = api_authenticated_user();
  api_require_permission($user, 'menu_consulta_boleta', 'No tienes permiso para ver boletas.');
  $isAdmin = api_is_admin($user);
  if (empty($user['menu_visualizar_boleta']) && !$isAdmin) {
    api_response(403, ['success' => false, 'message' => 'No tienes permiso para ver boletas.']);
  }

  $id = filter_var($_GET['id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
  if ($id === false) {
    api_response(400, ['success' => false, 'message' => 'El identificador de la boleta no es válido.']);
  }

  try {
    $statement = $pdo->prepare(
      'SELECT id, numero_dni, ruta_archivo, archivo FROM boleta WHERE id=?'
    );
    $statement->execute([$id]);
    $boleta = $statement->fetch();
  } catch (PDOException $exception) {
    api_database_error($exception);
  }
  if (!$boleta || (!$isAdmin && $boleta['numero_dni'] !== $user['usu_usuario'])) {
    api_response(404, ['success' => false, 'message' => 'No se encontró la boleta solicitada.']);
  }

  $boletasRoot = realpath(__DIR__.'/boletas');
  if ($boletasRoot === false) {
    api_response(404, ['success' => false, 'message' => 'No se encontró el archivo de la boleta.']);
  }
  $filePath = realpath(
    $boletasRoot.DIRECTORY_SEPARATOR.basename($boleta['ruta_archivo'])
      .DIRECTORY_SEPARATOR.basename($boleta['archivo'])
  );
  if ($filePath === false
      || !str_starts_with($filePath, $boletasRoot.DIRECTORY_SEPARATOR)
      || !is_file($filePath)) {
    api_response(404, ['success' => false, 'message' => 'No se encontró el archivo de la boleta en /boletas.']);
  }

  try {
    $pdo->prepare('UPDATE boleta SET visualizacion=NOW(), direccion_ip=? WHERE id=?')
      ->execute([$_SERVER['REMOTE_ADDR'] ?? '', $id]);
  } catch (PDOException $exception) {
    api_database_error($exception);
  }

  $disposition = (($_GET['download'] ?? '') === '1') ? 'attachment' : 'inline';
  $downloadName = basename((string)$boleta['archivo']) ?: ('boleta-'.$id.'.pdf');
  header('Content-Type: application/pdf');
  header('Content-Disposition: '.$disposition.'; filename="'.$downloadName.'"');
  header('Content-Length: '.filesize($filePath));
  header('Cache-Control: private, no-store');
  readfile($filePath);
  exit;
}

if ($action === 'empleados' && $method === 'GET') {
  $user = api_authenticated_user();
  api_require_permission($user, 'menu_empleado', 'No tienes permiso para gestionar empleados.');

  $q = trim((string)($_GET['q'] ?? ''));
  try {
    $statement = $pdo->prepare(
      "SELECT empleado_id, emple_nombre, emple_apepat, emple_apemat, emple_nrodocumento,
              emple_movil, emple_email, emple_estatus, emple_direccion, cargo, modalidad,
              regimen, emple_fechanacimiento, emple_feccreacion
       FROM empleado
       WHERE CONCAT_WS(' ', emple_nombre, emple_apepat, emple_apemat, emple_nrodocumento) LIKE ?
       ORDER BY empleado_id DESC
       LIMIT 100"
    );
    $statement->execute(["%$q%"]);
    $empleados = array_map(static function (array $row): array {
      return [
        'id' => (int)$row['empleado_id'],
        'nombre' => (string)($row['emple_nombre'] ?? ''),
        'apepat' => (string)($row['emple_apepat'] ?? ''),
        'apemat' => (string)($row['emple_apemat'] ?? ''),
        'dni' => (string)($row['emple_nrodocumento'] ?? ''),
        'movil' => (string)($row['emple_movil'] ?? ''),
        'email' => (string)($row['emple_email'] ?? ''),
        'estatus' => (string)$row['emple_estatus'],
        'direccion' => (string)$row['emple_direccion'],
        'cargo' => (string)$row['cargo'],
        'modalidad' => (string)$row['modalidad'],
        'regimen' => (string)$row['regimen'],
        'fechanacimiento' => (string)$row['emple_fechanacimiento'],
        'feccreacion' => (string)($row['emple_feccreacion'] ?? ''),
      ];
    }, $statement->fetchAll());
  } catch (PDOException $exception) {
    api_database_error($exception);
  }

  api_response(200, ['success' => true, 'data' => ['empleados' => $empleados]]);
}

if ($action === 'empleado_save' && $method === 'POST') {
  $user = api_authenticated_user();
  api_require_permission($user, 'menu_empleado', 'No tienes permiso para gestionar empleados.');

  $body = api_read_json();
  $id = filter_var($body['id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
  $nombre = trim((string)($body['nombre'] ?? ''));
  $apepat = trim((string)($body['apepat'] ?? ''));
  $apemat = trim((string)($body['apemat'] ?? ''));
  $dni = trim((string)($body['dni'] ?? ''));
  $movil = trim((string)($body['movil'] ?? ''));
  $email = trim((string)($body['email'] ?? ''));
  $estatus = (($body['estatus'] ?? 'ACTIVO') === 'INACTIVO') ? 'INACTIVO' : 'ACTIVO';
  $direccion = trim((string)($body['direccion'] ?? ''));
  $cargo = trim((string)($body['cargo'] ?? ''));
  $modalidad = trim((string)($body['modalidad'] ?? ''));
  $regimen = trim((string)($body['regimen'] ?? ''));
  $nacimiento = trim((string)($body['fechanacimiento'] ?? ''));
  if ($nacimiento === '') {
    $nacimiento = '1900-01-01';
  }

  if ($nombre === '' || $apepat === '' || $dni === '') {
    api_response(400, ['success' => false, 'message' => 'Nombre, apellido paterno y DNI son obligatorios.']);
  }

  try {
    if ($id !== false && $id !== null) {
      $pdo->prepare(
        'UPDATE empleado SET emple_nombre=?, emple_apepat=?, emple_apemat=?, emple_nrodocumento=?,
         emple_movil=?, emple_email=?, emple_estatus=?, emple_direccion=?, cargo=?, modalidad=?,
         regimen=?, emple_fechanacimiento=? WHERE empleado_id=?'
      )->execute([
        $nombre, $apepat, $apemat, $dni, $movil, $email, $estatus,
        $direccion, $cargo, $modalidad, $regimen, $nacimiento, $id,
      ]);
      api_response(200, ['success' => true, 'message' => 'Empleado actualizado.', 'data' => ['id' => $id]]);
    } else {
      $pdo->prepare(
        'INSERT INTO empleado (emple_nombre, emple_apepat, emple_apemat, emple_nrodocumento,
         emple_movil, emple_email, emple_estatus, emple_direccion, cargo, modalidad,
         regimen, emple_fechanacimiento, emple_feccreacion)
         VALUES (?,?,?,?,?,?,?,?,?,?,?,?,CURDATE())'
      )->execute([
        $nombre, $apepat, $apemat, $dni, $movil, $email, $estatus,
        $direccion, $cargo, $modalidad, $regimen, $nacimiento,
      ]);
      $newId = (int)$pdo->lastInsertId();
      api_response(200, ['success' => true, 'message' => 'Empleado creado.', 'data' => ['id' => $newId]]);
    }
  } catch (PDOException $exception) {
    api_database_error($exception);
  }
}

if ($action === 'empleado_delete' && $method === 'POST') {
  $user = api_authenticated_user();
  api_require_permission($user, 'menu_empleado', 'No tienes permiso para eliminar empleados.');

  $body = api_read_json();
  $id = filter_var($body['id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
  if ($id === false) {
    api_response(400, ['success' => false, 'message' => 'El identificador del empleado no es válido.']);
  }

  try {
    $pdo->prepare('DELETE FROM empleado WHERE empleado_id=?')->execute([$id]);
  } catch (PDOException $exception) {
    api_database_error($exception);
  }

  api_response(200, ['success' => true, 'message' => 'Empleado eliminado.']);
}

if ($action === 'usuarios' && $method === 'GET') {
  $user = api_authenticated_user();
  api_require_permission($user, 'menu_usuario', 'No tienes permiso para gestionar usuarios.');

  $q = trim((string)($_GET['q'] ?? ''));
  try {
    $statement = $pdo->prepare(
      "SELECT u.usu_id, u.usu_usuario, u.empleado_id, u.area_id, u.usu_rol, u.usu_estatus,
              u.menu_empleado+0 AS menu_empleado,
              u.menu_usuario+0 AS menu_usuario,
              u.menu_cargar_boletas+0 AS menu_cargar_boletas,
              u.menu_consulta_boleta+0 AS menu_consulta_boleta,
              u.menu_visualizar_boleta+0 AS menu_visualizar_boleta,
              TRIM(CONCAT_WS(' ', e.emple_nombre, e.emple_apepat, e.emple_apemat)) AS empleado_nombre,
              a.area_nombre
       FROM usuario u
       LEFT JOIN empleado e ON e.empleado_id = u.empleado_id
       LEFT JOIN area a ON a.area_cod = u.area_id
       WHERE CONCAT_WS(' ', u.usu_usuario, e.emple_nombre, e.emple_apepat, e.emple_apemat) LIKE ?
       ORDER BY u.usu_id DESC
       LIMIT 100"
    );
    $statement->execute(["%$q%"]);
    $usuarios = array_map(static function (array $row): array {
      return [
        'id' => (int)$row['usu_id'],
        'dni' => (string)$row['usu_usuario'],
        'empleado_id' => $row['empleado_id'] !== null ? (int)$row['empleado_id'] : null,
        'empleado_nombre' => (string)($row['empleado_nombre'] ?? ''),
        'area_id' => $row['area_id'] !== null ? (int)$row['area_id'] : null,
        'area_nombre' => (string)($row['area_nombre'] ?? ''),
        'rol' => (string)$row['usu_rol'],
        'estatus' => (string)$row['usu_estatus'],
        'permissions' => [
          'empleados' => (bool)$row['menu_empleado'],
          'usuarios' => (bool)$row['menu_usuario'],
          'cargar_boletas' => (bool)$row['menu_cargar_boletas'],
          'consultar_boletas' => (bool)$row['menu_consulta_boleta'],
          'ver_boletas' => (bool)$row['menu_visualizar_boleta'],
        ],
      ];
    }, $statement->fetchAll());

    $areasStmt = $pdo->query("SELECT area_cod, area_nombre FROM area WHERE area_estado='ACTIVO' ORDER BY area_nombre");
    $areas = array_map(static function (array $a): array {
      return ['id' => (int)$a['area_cod'], 'nombre' => (string)$a['area_nombre']];
    }, $areasStmt->fetchAll());
  } catch (PDOException $exception) {
    api_database_error($exception);
  }

  api_response(200, ['success' => true, 'data' => ['usuarios' => $usuarios, 'areas' => $areas]]);
}

if ($action === 'usuario_save' && $method === 'POST') {
  $user = api_authenticated_user();
  api_require_permission($user, 'menu_usuario', 'No tienes permiso para gestionar usuarios.');

  $body = api_read_json();
  $id = filter_var($body['id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
  $dni = trim((string)($body['dni'] ?? ''));
  $password = (string)($body['password'] ?? '');
  $empleadoId = filter_var($body['empleado_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
  $areaId = filter_var($body['area_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
  $rol = in_array($body['rol'] ?? 'Usuario', ['Usuario', 'Jefe', 'Administrador'], true)
    ? (string)$body['rol']
    : 'Usuario';
  $estatus = (($body['estatus'] ?? 'ACTIVO') === 'INACTIVO') ? 'INACTIVO' : 'ACTIVO';
  $perms = is_array($body['permissions'] ?? null) ? $body['permissions'] : [];
  $m1 = !empty($perms['empleados']) ? 1 : 0;
  $m2 = !empty($perms['usuarios']) ? 1 : 0;
  $m3 = !empty($perms['cargar_boletas']) ? 1 : 0;
  $m4 = !empty($perms['consultar_boletas']) ? 1 : 0;
  $m5 = !empty($perms['ver_boletas']) ? 1 : 0;

  if ($dni === '') {
    api_response(400, ['success' => false, 'message' => 'El DNI/usuario es obligatorio.']);
  }

  try {
    if ($id !== false && $id !== null) {
      $pdo->prepare(
        'UPDATE usuario SET usu_usuario=?, empleado_id=?, area_id=?, usu_rol=?, usu_estatus=?,
         menu_empleado=?, menu_usuario=?, menu_cargar_boletas=?, menu_consulta_boleta=?, menu_visualizar_boleta=?,
         usu_fecupdate=CURDATE() WHERE usu_id=?'
      )->execute([
        $dni, $empleadoId ?: null, $areaId ?: null, $rol, $estatus,
        $m1, $m2, $m3, $m4, $m5, $id,
      ]);
      if ($password !== '') {
        $pdo->prepare('UPDATE usuario SET usu_contra=? WHERE usu_id=?')
          ->execute([password_hash($password, PASSWORD_DEFAULT), $id]);
      }
      api_response(200, ['success' => true, 'message' => 'Usuario actualizado.', 'data' => ['id' => $id]]);
    } else {
      $hash = password_hash($password !== '' ? $password : '123456', PASSWORD_DEFAULT);
      $pdo->prepare(
        "INSERT INTO usuario (usu_usuario, empleado_id, area_id, usu_rol, usu_estatus,
         menu_empleado, menu_usuario, menu_cargar_boletas, menu_consulta_boleta, menu_visualizar_boleta,
         usu_contra, usu_feccreacion, google_auth_code, acceso)
         VALUES (?,?,?,?,?,?,?,?,?,?,?,CURDATE(),'',1)"
      )->execute([
        $dni, $empleadoId ?: null, $areaId ?: null, $rol, $estatus,
        $m1, $m2, $m3, $m4, $m5, $hash,
      ]);
      $newId = (int)$pdo->lastInsertId();
      api_response(200, ['success' => true, 'message' => 'Usuario creado.', 'data' => ['id' => $newId]]);
    }
  } catch (PDOException $exception) {
    api_database_error($exception);
  }
}

if ($action === 'usuario_delete' && $method === 'POST') {
  $user = api_authenticated_user();
  api_require_permission($user, 'menu_usuario', 'No tienes permiso para eliminar usuarios.');

  $body = api_read_json();
  $id = filter_var($body['id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
  if ($id === false) {
    api_response(400, ['success' => false, 'message' => 'El identificador del usuario no es válido.']);
  }
  if ((int)$user['usu_id'] === $id) {
    api_response(400, ['success' => false, 'message' => 'No puedes eliminar tu propio usuario activo.']);
  }

  try {
    $pdo->prepare('DELETE FROM usuario WHERE usu_id=?')->execute([$id]);
  } catch (PDOException $exception) {
    api_database_error($exception);
  }

  api_response(200, ['success' => true, 'message' => 'Usuario eliminado.']);
}

if ($action === 'periodos' && $method === 'GET') {
  $user = api_authenticated_user();
  api_require_permission($user, 'menu_cargar_boletas', 'No tienes permiso para gestionar periodos.');

  try {
    $stmt = $pdo->query(
      'SELECT p.id_periodo, p.anno, p.mes, p.nombremes, p.ruta, p.archivo, p.estado, p.estado_proceso,
              (SELECT COUNT(*) FROM periodo_anexo a WHERE a.id_periodo=p.id_periodo) AS anexos_count,
              (SELECT COUNT(*) FROM boleta b WHERE b.anno=p.anno AND b.mes=p.mes) AS boletas_count
       FROM periodo p
       ORDER BY p.anno DESC, p.mes DESC'
    );
    $periodos = array_map(static function (array $p): array {
      return [
        'id' => (int)$p['id_periodo'],
        'anno' => (int)$p['anno'],
        'mes' => (int)$p['mes'],
        'nombremes' => (string)$p['nombremes'],
        'ruta' => (string)$p['ruta'],
        'archivo' => (string)$p['archivo'],
        'estado' => (string)$p['estado'],
        'estado_proceso' => (string)$p['estado_proceso'],
        'anexos_count' => (int)$p['anexos_count'],
        'boletas_count' => (int)$p['boletas_count'],
      ];
    }, $stmt->fetchAll());
  } catch (PDOException $exception) {
    api_database_error($exception);
  }

  api_response(200, ['success' => true, 'data' => ['periodos' => $periodos]]);
}

if ($action === 'periodo_create' && $method === 'POST') {
  $user = api_authenticated_user();
  api_require_permission($user, 'menu_cargar_boletas', 'No tienes permiso para crear periodos.');

  $body = api_read_json();
  $anno = filter_var($body['anno'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 2000, 'max_range' => 2100]]);
  $mes = filter_var($body['mes'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1, 'max_range' => 12]]);
  $nombremes = strtoupper(trim((string)($body['nombremes'] ?? '')));

  if ($anno === false || $mes === false || $nombremes === '') {
    api_response(400, ['success' => false, 'message' => 'Año, mes y nombre del mes son obligatorios.']);
  }

  $ruta = "BOLETAS_{$nombremes}_{$anno}";
  $archivo = sprintf('%d_%02d.pdf', $anno, $mes);

  try {
    $pdo->prepare(
      "INSERT INTO periodo (anno, mes, nombremes, ruta, archivo, estado, estado_proceso)
       VALUES (?,?,?,?,?,'ACTIVO','SIN PROCESAR')"
    )->execute([$anno, $mes, $nombremes, $ruta, $archivo]);
    $newId = (int)$pdo->lastInsertId();
  } catch (PDOException $exception) {
    api_database_error($exception);
  }

  api_response(200, [
    'success' => true,
    'message' => 'Periodo creado.',
    'data' => ['id' => $newId],
  ]);
}

if ($action === 'profile' && $method === 'GET') {
  $user = api_authenticated_user();
  try {
    $stmt = $pdo->prepare(
      'SELECT u.usu_id, u.usu_usuario, u.usu_rol, u.usu_estatus, u.empleado_id, u.area_id,
              e.emple_nombre, e.emple_apepat, e.emple_apemat, e.emple_email, e.emple_movil,
              e.emple_direccion, e.cargo, e.modalidad, e.regimen,
              a.area_nombre
       FROM usuario u
       LEFT JOIN empleado e ON e.empleado_id = u.empleado_id
       LEFT JOIN area a ON a.area_cod = u.area_id
       WHERE u.usu_id=?'
    );
    $stmt->execute([$user['usu_id']]);
    $row = $stmt->fetch() ?: [];
  } catch (PDOException $exception) {
    api_database_error($exception);
  }

  api_response(200, [
    'success' => true,
    'data' => [
      'user' => api_public_user($user),
      'empleado' => [
        'nombre' => (string)($row['emple_nombre'] ?? ''),
        'apepat' => (string)($row['emple_apepat'] ?? ''),
        'apemat' => (string)($row['emple_apemat'] ?? ''),
        'email' => (string)($row['emple_email'] ?? ''),
        'movil' => (string)($row['emple_movil'] ?? ''),
        'direccion' => (string)($row['emple_direccion'] ?? ''),
        'cargo' => (string)($row['cargo'] ?? ''),
        'modalidad' => (string)($row['modalidad'] ?? ''),
        'regimen' => (string)($row['regimen'] ?? ''),
        'area' => (string)($row['area_nombre'] ?? ''),
      ],
    ],
  ]);
}

if ($action === 'change_password' && $method === 'POST') {
  $user = api_authenticated_user();
  $body = api_read_json();
  $currentPassword = (string)($body['current_password'] ?? '');
  $newPassword = (string)($body['new_password'] ?? '');

  if ($currentPassword === '' || strlen($newPassword) < 6) {
    api_response(400, [
      'success' => false,
      'message' => 'Ingresa tu contraseña actual y una nueva de al menos 6 caracteres.',
    ]);
  }

  try {
    $verified = authenticate_user($pdo, (string)$user['usu_usuario'], $currentPassword);
    if (!$verified) {
      api_response(401, ['success' => false, 'message' => 'La contraseña actual no es correcta.']);
    }
    $pdo->prepare('UPDATE usuario SET usu_contra=?, usu_fecupdate=CURDATE() WHERE usu_id=?')
      ->execute([password_hash($newPassword, PASSWORD_DEFAULT), $user['usu_id']]);
  } catch (PDOException $exception) {
    api_database_error($exception);
  }

  api_response(200, ['success' => true, 'message' => 'Contraseña actualizada correctamente.']);
}

if ($action === 'logout' && $method === 'POST') {
  api_read_json();
  api_authenticated_user();
  $_SESSION = [];
  if (ini_get('session.use_cookies')) {
    $cookie = session_get_cookie_params();
    setcookie(session_name(), '', [
      'expires' => time() - 42000,
      'path' => $cookie['path'],
      'domain' => $cookie['domain'],
      'secure' => $cookie['secure'],
      'httponly' => $cookie['httponly'],
      'samesite' => $cookie['samesite'] ?? 'Lax',
    ]);
  }
  session_destroy();
  api_response(200, ['success' => true, 'message' => 'Sesión cerrada.']);
}

if ($action === '') {
  api_response(400, ['success' => false, 'message' => 'Indica una acción para la API.']);
}

api_response(404, ['success' => false, 'message' => 'La acción solicitada no existe.']);
