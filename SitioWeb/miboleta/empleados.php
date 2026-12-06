<?php require 'config.php'; need('menu_empleado');
$f=['emple_nombre','emple_apepat','emple_apemat','emple_nrodocumento','emple_movil','emple_email','emple_estatus','emple_direccion','cargo','modalidad','regimen'];
if($_SERVER['REQUEST_METHOD']==='POST'){
  $v=array_map(fn($k)=>trim($_POST[$k]??''),$f); $nac=$_POST['emple_fechanacimiento']?:'1900-01-01'; $id=(int)($_POST['id']??0);
  if(isset($_POST['del'])) $pdo->prepare("DELETE FROM empleado WHERE empleado_id=?")->execute([(int)$_POST['del']]);
  elseif($id) $pdo->prepare("UPDATE empleado SET ".implode('=?,',$f)."=?, emple_fechanacimiento=? WHERE empleado_id=?")->execute([...$v,$nac,$id]);
  else $pdo->prepare("INSERT INTO empleado (".implode(',',$f).",emple_fechanacimiento,emple_feccreacion) VALUES (".rtrim(str_repeat('?,',count($f)),',').",?,CURDATE())")->execute([...$v,$nac]);
  header('Location: empleados.php'); exit; }
$q=trim($_GET['q']??''); $edit=null;
if(isset($_GET['e'])){ $s=$pdo->prepare("SELECT * FROM empleado WHERE empleado_id=?"); $s->execute([(int)$_GET['e']]); $edit=$s->fetch(); }
$s=$pdo->prepare("SELECT * FROM empleado WHERE CONCAT_WS(' ',emple_nombre,emple_apepat,emple_apemat,emple_nrodocumento) LIKE ? ORDER BY empleado_id DESC LIMIT 100"); $s->execute(["%$q%"]);
head('Empleados'); ?>
<div class="card"><form method="post" class="row"><?=csrf_field()?><input type="hidden" name="id" value="<?=e($edit['empleado_id']??'')?>">
<?php foreach(['emple_nombre'=>'Nombres','emple_apepat'=>'Ap. paterno','emple_apemat'=>'Ap. materno','emple_nrodocumento'=>'DNI','emple_movil'=>'Móvil','emple_email'=>'Email','emple_direccion'=>'Dirección','cargo'=>'Cargo','modalidad'=>'Modalidad','regimen'=>'Régimen'] as $k=>$l)
 echo "<label>$l<input name=\"$k\" value=\"".e($edit[$k]??'')."\"></label>"; ?>
<label>Nacimiento<input type="date" name="emple_fechanacimiento" value="<?=e($edit['emple_fechanacimiento']??'')?>"></label>
<label>Estado<select name="emple_estatus"><?php foreach(['ACTIVO','INACTIVO'] as $o) echo '<option'.(($edit['emple_estatus']??'')==$o?' selected':'').">$o</option>"; ?></select></label>
<button><?=$edit?'Guardar cambios':'Agregar empleado'?></button></form></div>
<form class="row"><label>Buscar<input name="q" value="<?=e($q)?>"></label><button>Buscar</button></form><br>
<div class="card"><table><tr><th>ID</th><th>Nombre</th><th>DNI</th><th>Email</th><th>Estado</th><th></th></tr>
<?php foreach($s as $r): ?><tr><td><?=$r['empleado_id']?></td><td><?=e(trim("$r[emple_nombre] $r[emple_apepat] $r[emple_apemat]"))?></td><td><?=e($r['emple_nrodocumento'])?></td><td><?=e($r['emple_email'])?></td><td><?=e($r['emple_estatus'])?></td>
<td><a class="btn alt" href="?e=<?=$r['empleado_id']?>">Editar</a>
<form method="post" style="display:inline" onsubmit="return confirm('¿Eliminar?')"><?=csrf_field()?><button class="red" name="del" value="<?=$r['empleado_id']?>">Eliminar</button></form></td></tr><?php endforeach ?></table></div>
<?php foot();
