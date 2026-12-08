<!DOCTYPE html>
<html lang="es">
<head>
	<meta charset="utf-8">
	<meta name="viewport" content="width=device-width, initial-scale=1">
	<!-- Tipografías (si no hay internet se usan las del sistema) -->
	<link rel="preconnect" href="https://fonts.googleapis.com">
	<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Poppins:wght@500;600;700&family=Nunito+Sans:wght@400;600;700&display=swap">
	<link rel="icon" type="image/svg+xml" href="../img/favicon.svg">
	<link rel="stylesheet" type="text/css" href="../css/w3.css">
	<link rel="stylesheet" type="text/css" href="../css/app.css">
	<script src="../js/jquery.js"></script>
	<script src="../js/app.js" defer></script>
	<title><?=h($titulo ?? 'RutasVenezuela')?> · RutasVenezuela</title>
</head>
<body class="<?=empty($_SESSION['bd_usuario']) ? 'sin-sesion' : ''?>">

<?php if (!empty($_SESSION['bd_usuario'])): ?>
<nav class="barra-superior no-imprimir">
	<a href="Inicio.php" class="marca"><span class="logo"><?=icono('montana')?></span> <span>Rutas<b>Venezuela</b></span></a>
	<div class="enlaces">
		<a href="Inicio.php" class="<?=menuActivo('Inicio.php', 'TablaConsultar.php', 'TablaFormulario.php', 'Procedimiento.php')?>"><?=icono('inicio')?> Inicio</a>
		<a href="Consultas.php" class="<?=menuActivo('Consultas.php', 'Consulta.php')?>"><?=icono('buscar')?> Consultas</a>
		<a href="Reportes.php" class="<?=menuActivo('Reportes.php', 'Reporte.php')?>"><?=icono('grafico')?> Reportes</a>
		<span class="sesion">
			<span class="avatar"><?=icono('persona')?></span>
			<span>
				<?php if (!empty($_SESSION['actor'])): /* [Autor: Carlos Belfort] HU-53: muestra el actor que entró */ ?>
				<b><?=h($_SESSION['actor']['nombre'])?></b><br>
				<small><?=h($_SESSION['actor']['etiqueta'])?> · <?=h($_SESSION['actor']['id'])?></small>
				<?php else: ?>
				<b><?=h(CUENTAS_WEB[$_SESSION['bd_usuario']] ?? $_SESSION['bd_usuario'])?></b><br>
				<small><?=h($_SESSION['bd_usuario'])?> · <?=h($_SESSION['rol'] ?? '-')?></small>
				<?php endif; ?>
			</span>
		</span>
		<a href="Salir.php" class="salir"><?=icono('salir')?> Salir</a>
	</div>
</nav>
<?php endif; ?>

<main class="contenido">
