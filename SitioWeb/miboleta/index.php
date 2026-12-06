<?php require 'config.php'; need(); head('Inicio');
$n=fn($q)=>$pdo->query($q)->fetchColumn(); ?>
<div class="stats">
<div class="card"><b><?=$n("SELECT COUNT(*) FROM empleado")?></b><br>Empleados</div>
<div class="card"><b><?=$n("SELECT COUNT(*) FROM usuario WHERE usu_estatus='ACTIVO'")?></b><br>Usuarios activos</div>
<div class="card"><b><?=$n("SELECT COUNT(*) FROM boleta")?></b><br>Boletas cargadas</div>
<div class="card"><b><?=$n("SELECT COUNT(*) FROM area")?></b><br>Áreas</div></div>
<div class="card"><h3>Últimos periodos</h3><table><tr><th>Periodo</th><th>Estado</th><th>Proceso</th></tr>
<?php foreach($pdo->query("SELECT * FROM periodo ORDER BY anno DESC, mes DESC LIMIT 6") as $p): ?>
<tr><td><?=e($p['nombremes'].' '.$p['anno'])?></td><td><?=e($p['estado'])?></td><td><?=e($p['estado_proceso'])?></td></tr><?php endforeach ?></table></div>
<?php foot();
