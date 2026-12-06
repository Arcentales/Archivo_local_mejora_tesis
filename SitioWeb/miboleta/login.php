<?php require 'config.php'; require 'auth.php'; $err='';
if($_SERVER['REQUEST_METHOD']==='POST'){
  $r=authenticate_user($pdo, trim($_POST['dni'] ?? ''), (string)($_POST['clave'] ?? ''));
  if($r){ session_regenerate_id(true); $_SESSION['u']=$r; header('Location: index.php'); exit; }
  $err='DNI o contraseña incorrectos.';
}
head('Ingresar'); ?>
<div class="card" style="max-width:380px"><form method="post"><?=csrf_field()?>
<label>DNI<input name="dni" required autofocus></label><br><label>Contraseña<input type="password" name="clave" required></label><br>
<?php if($err) echo '<p class="err">'.e($err).'</p>'; ?><button>Ingresar</button></form></div><?php foot();
