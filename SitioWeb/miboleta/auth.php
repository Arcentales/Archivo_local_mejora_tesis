<?php

function authenticate_user(PDO $pdo, string $dni, string $password): ?array
{
  $statement = $pdo->prepare(
    "SELECT u.*,
      menu_empleado+0 AS m1,
      menu_usuario+0 AS m2,
      menu_cargar_boletas+0 AS m3,
      menu_consulta_boleta+0 AS m4,
      menu_visualizar_boleta+0 AS m5
    FROM usuario u
    WHERE usu_usuario=? AND usu_estatus='ACTIVO'"
  );
  $statement->execute([$dni]);
  $user = $statement->fetch();

  if (!$user) return null;

  $storedPassword = (string)$user['usu_contra'];
  $valid = str_starts_with($storedPassword, '$2y$')
    ? password_verify($password, $storedPassword)
    : hash_equals($storedPassword, $password);

  if (!$valid) return null;

  foreach ([
    'menu_empleado' => 'm1',
    'menu_usuario' => 'm2',
    'menu_cargar_boletas' => 'm3',
    'menu_consulta_boleta' => 'm4',
    'menu_visualizar_boleta' => 'm5',
  ] as $field => $alias) {
    $user[$field] = (int)$user[$alias];
    unset($user[$alias]);
  }

  unset($user['usu_contra']);
  return $user;
}
