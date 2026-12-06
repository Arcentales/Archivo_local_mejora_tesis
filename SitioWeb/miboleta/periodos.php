<?php require 'config.php'; need('menu_cargar_boletas');
if($_SERVER['REQUEST_METHOD']==='POST'){
  $a=(int)$_POST['anno']; $mes=(int)$_POST['mes']; $nom=strtoupper($_POST['nombremes']); $ruta="BOLETAS_{$nom}_$a";
  $pdo->prepare("INSERT INTO periodo (anno,mes,nombremes,ruta,archivo,estado,estado_proceso) VALUES (?,?,?,?,?,'ACTIVO','SIN PROCESAR')")->execute([$a,$mes,$nom,$ruta,sprintf('%d_%02d.pdf',$a,$mes)]);
  header('Location: periodos.php'); exit; }
head('Periodos'); ?>
<div class="card"><form method="post" class="row"><?=csrf_field()?>
<label>Año<input type="number" name="anno" value="<?=date('Y')?>" required></label><label>Mes (1-12)<input type="number" min="1" max="12" name="mes" required></label>
<label>Nombre del mes<input name="nombremes" placeholder="ENERO" required></label><button>Crear periodo</button></form></div>
<div class="card"><table><tr><th>Periodo</th><th>Carpeta</th><th>Estado</th><th>Proceso</th><th>Anexos</th><th>Boletas</th></tr>
<?php foreach($pdo->query("SELECT p.*,(SELECT COUNT(*) FROM periodo_anexo a WHERE a.id_periodo=p.id_periodo) na,(SELECT COUNT(*) FROM boleta b WHERE b.anno=p.anno AND b.mes=p.mes) nb FROM periodo p ORDER BY anno DESC,mes DESC") as $p): ?>
<tr><td><?=e($p['nombremes'].' '.$p['anno'])?></td><td><?=e($p['ruta'])?></td><td><?=e($p['estado'])?></td><td><?=e($p['estado_proceso'])?></td><td><?=$p['na']?></td><td><?=$p['nb']?></td></tr><?php endforeach ?></table></div>
<?php foot();
