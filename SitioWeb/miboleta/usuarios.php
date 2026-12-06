<?php require 'config.php'; need('menu_usuario');
$m=['menu_empleado','menu_usuario','menu_cargar_boletas','menu_consulta_boleta','menu_visualizar_boleta'];
if($_SERVER['REQUEST_METHOD']==='POST'){
  if(isset($_POST['del'])) $pdo->prepare("DELETE FROM usuario WHERE usu_id=?")->execute([(int)$_POST['del']]);
  else{ $id=(int)($_POST['id']??0); $b=array_map(fn($k)=>isset($_POST[$k])?1:0,$m);
    $c=[$_POST['usu_usuario'],(int)$_POST['empleado_id']?:null,(int)$_POST['area_id']?:null,$_POST['usu_rol'],$_POST['usu_estatus'],...$b];
    if($id){ $pdo->prepare("UPDATE usuario SET usu_usuario=?,empleado_id=?,area_id=?,usu_rol=?,usu_estatus=?,".implode('=?,',$m)."=?,usu_fecupdate=CURDATE() WHERE usu_id=?")->execute([...$c,$id]);
      if($_POST['clave']!=='') $pdo->prepare("UPDATE usuario SET usu_contra=? WHERE usu_id=?")->execute([password_hash($_POST['clave'],PASSWORD_DEFAULT),$id]); }
    else $pdo->prepare("INSERT INTO usuario (usu_usuario,empleado_id,area_id,usu_rol,usu_estatus,".implode(',',$m).",usu_contra,usu_feccreacion,google_auth_code,acceso) VALUES (?,?,?,?,?,?,?,?,?,?,?,CURDATE(),'',1)")->execute([...$c,password_hash($_POST['clave']?:'123456',PASSWORD_DEFAULT)]);
  } header('Location: usuarios.php'); exit; }
$edit=null; if(isset($_GET['e'])){ $cols=implode(',',array_map(fn($k)=>"$k+0 AS $k",$m)); $s=$pdo->prepare("SELECT usu_id,usu_usuario,empleado_id,area_id,usu_rol,usu_estatus,$cols FROM usuario WHERE usu_id=?"); $s->execute([(int)$_GET['e']]); $edit=$s->fetch(); }
$areas=$pdo->query("SELECT area_cod,area_nombre FROM area ORDER BY area_nombre")->fetchAll();
head('Usuarios'); ?>
<div class="card"><form method="post" class="row"><?=csrf_field()?><input type="hidden" name="id" value="<?=e($edit['usu_id']??'')?>">
<label>Usuario (DNI)<input name="usu_usuario" required value="<?=e($edit['usu_usuario']??'')?>"></label>
<label>Contraseña<input type="password" name="clave" placeholder="<?=$edit?'(sin cambios)':'123456'?>"></label>
<label>Empleado ID<input type="number" name="empleado_id" value="<?=e($edit['empleado_id']??'')?>"></label>
<label>Área<select name="area_id"><option value="">—</option><?php foreach($areas as $a) echo '<option value="'.$a['area_cod'].'"'.(($edit['area_id']??0)==$a['area_cod']?' selected':'').'>'.e($a['area_nombre']).'</option>'; ?></select></label>
<label>Rol<select name="usu_rol"><?php foreach(['Usuario','Jefe','Administrador'] as $o) echo '<option'.(($edit['usu_rol']??'')==$o?' selected':'').">$o</option>"; ?></select></label>
<label>Estado<select name="usu_estatus"><?php foreach(['ACTIVO','INACTIVO'] as $o) echo '<option'.(($edit['usu_estatus']??'')==$o?' selected':'').">$o</option>"; ?></select></label>
<?php foreach($m as $k) echo '<label><span><input type="checkbox" name="'.$k.'"'.(!empty($edit[$k])?' checked':'').'> '.e(str_replace('_',' ',$k)).'</span></label>'; ?>
<button><?=$edit?'Guardar cambios':'Crear usuario'?></button></form></div>
<div class="card"><table><tr><th>ID</th><th>Usuario</th><th>Empleado</th><th>Rol</th><th>Estado</th><th></th></tr>
<?php foreach($pdo->query("SELECT u.*,TRIM(CONCAT_WS(' ',e.emple_nombre,e.emple_apepat)) AS n FROM usuario u LEFT JOIN empleado e USING(empleado_id) ORDER BY usu_id DESC LIMIT 100") as $r): ?>
<tr><td><?=$r['usu_id']?></td><td><?=e($r['usu_usuario'])?></td><td><?=e($r['n'])?></td><td><?=e($r['usu_rol'])?></td><td><?=e($r['usu_estatus'])?></td>
<td><a class="btn alt" href="?e=<?=$r['usu_id']?>">Editar</a>
<form method="post" style="display:inline" onsubmit="return confirm('¿Eliminar?')"><?=csrf_field()?><button class="red" name="del" value="<?=$r['usu_id']?>">Eliminar</button></form></td></tr><?php endforeach ?></table></div>
<?php foot();
