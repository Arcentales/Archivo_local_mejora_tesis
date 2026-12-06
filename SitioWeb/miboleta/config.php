<?php
// ---- Ajusta estos datos ----
const DB_HOST='localhost', DB_NAME='miboletaapi', DB_USER='root', DB_PASS='';
ini_set('session.cookie_httponly', '1');
ini_set('session.cookie_samesite', 'Lax');
session_start();
$pdo = new PDO('mysql:host='.DB_HOST.';dbname='.DB_NAME.';charset=utf8mb4', DB_USER, DB_PASS,
  [PDO::ATTR_ERRMODE=>PDO::ERRMODE_EXCEPTION, PDO::ATTR_DEFAULT_FETCH_MODE=>PDO::FETCH_ASSOC]);
function e($v){ return htmlspecialchars((string)$v, ENT_QUOTES, 'UTF-8'); }
function csrf(){ return $_SESSION['t'] ??= bin2hex(random_bytes(16)); }
function csrf_field(){ return '<input type="hidden" name="t" value="'.csrf().'">'; }
if (!defined('API_REQUEST') && $_SERVER['REQUEST_METHOD']==='POST' && !hash_equals(csrf(), $_POST['t'] ?? '')) die('Token inválido');
function user(){ return $_SESSION['u'] ?? null; }
function need($menu=null){
  if(!user()){ header('Location: login.php'); exit; }
  if($menu && empty(user()[$menu])){ http_response_code(403); die('Sin permiso'); }
}
function head($title){ $u=user(); $f=basename($_SERVER['PHP_SELF']); ?>
<!doctype html><html lang="es"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title><?=e($title)?> · MiBoleta</title><link rel="stylesheet" href="assets/style.css"></head><body>
<?php if($u): ?><nav><b>MiBoleta</b>
<a href="index.php" class="<?=$f=='index.php'?'on':''?>">Inicio</a>
<?php foreach([['menu_empleado','empleados.php','Empleados'],['menu_usuario','usuarios.php','Usuarios'],['menu_cargar_boletas','periodos.php','Periodos'],['menu_consulta_boleta','boletas.php','Boletas']] as [$m,$p,$l])
  if(!empty($u[$m])) echo '<a href="'.$p.'" class="'.($f==$p?'on':'').'">'.$l.'</a>'; ?>
<span><?=e($u['usu_usuario'])?> (<?=e($u['usu_rol'])?>) <a href="logout.php">Salir</a></span></nav><?php endif; ?>
<main><h1><?=e($title)?></h1><?php }
function foot(){ echo '</main></body></html>'; }
