<?php require 'config.php'; need('menu_consulta_boleta'); $u=user();
$admin = in_array($u['usu_rol'],['Administrador','Jefe']) || $u['menu_empleado'];
if(isset($_GET['ver'])){ // visualizar PDF y registrar acceso
  $s=$pdo->prepare("SELECT * FROM boleta WHERE id=?"); $s->execute([(int)$_GET['ver']]); $b=$s->fetch();
  if(!$b || (!$admin && $b['numero_dni']!==$u['usu_usuario'])) die('No autorizado');
  $path=__DIR__.'/boletas/'.basename($b['ruta_archivo']).'/'.basename($b['archivo']);
  if(!is_file($path)) die('Archivo no encontrado en /boletas');
  $pdo->prepare("UPDATE boleta SET visualizacion=NOW(),direccion_ip=? WHERE id=?")->execute([$_SERVER['REMOTE_ADDR'],$b['id']]);
  $disp = isset($_GET['dl']) ? 'attachment' : 'inline';
  header('Content-Type: application/pdf');
  header('Content-Disposition: '.$disp.'; filename="'.basename($b['archivo']).'"');
  readfile($path); exit; }
$anno=(int)($_GET['anno']??0); $mes=(int)($_GET['mes']??0); $dni=trim($_GET['dni']??'');
$w=['1=1']; $a=[];
if(!$admin){ $w[]='numero_dni=?'; $a[]=$u['usu_usuario']; } elseif($dni!==''){ $w[]='numero_dni LIKE ?'; $a[]="%$dni%"; }
if($anno){ $w[]='anno=?'; $a[]=$anno; } if($mes){ $w[]='mes=?'; $a[]=$mes; }
$s=$pdo->prepare("SELECT * FROM boleta WHERE ".implode(' AND ',$w)." ORDER BY anno DESC,mes DESC,id DESC LIMIT 200"); $s->execute($a);
head('Boletas'); ?>
<form class="row"><?php if($admin) echo '<label>DNI<input name="dni" value="'.e($dni).'"></label>'; ?>
<label>Año<input type="number" name="anno" value="<?=$anno?:''?>"></label><label>Mes<input type="number" min="1" max="12" name="mes" value="<?=$mes?:''?>"></label><button>Filtrar</button></form><br>
<div class="card"><table><tr><th>DNI</th><th>Periodo</th><th>Código</th><th>Última visualización</th><th></th></tr>
<?php foreach($s as $b): ?><tr><td><?=e($b['numero_dni'])?></td><td><?=e($b['anno'].'-'.$b['mes'])?></td><td><?=e($b['codigo_verificacion'])?></td>
<td><?=str_starts_with($b['visualizacion'],'0000')?'Nunca':e($b['visualizacion'].' · '.$b['direccion_ip'])?></td>
<td><?php if(!empty($u['menu_visualizar_boleta'])||$admin) echo '<a class="btn" target="_blank" href="?ver='.$b['id'].'">Ver PDF</a> <a class="btn" href="?ver='.$b['id'].'&dl=1">Descargar</a>'; ?></td></tr><?php endforeach ?></table></div>
<?php foot();
