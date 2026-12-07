<?php include(__DIR__ . "/plantilla_inicio.php"); ?>

<?php include(__DIR__ . "/mensaje.php"); ?>
<?php if (!empty($_SESSION['msg'])) { $msg = $_SESSION['msg']; $msgError = $_SESSION['msg_error'] ?? false; unset($_SESSION['msg'], $_SESSION['msg_error']); include(__DIR__ . "/mensaje.php"); } ?>

<?php
// Cifras de la portada (solo lo que el rol conectado puede ver)
$totalModulos = 0; $totalTablas = 0;
foreach ($menu ?? [] as $modulos) { $totalModulos += count($modulos); foreach ($modulos as $t) $totalTablas += count($t); }
?>
<section class="portada">
	<div>
		<p><?=icono('brujula')?> Plataforma de turismo de Venezuela</p>
		<h1>Bienvenido, <?=h(CUENTAS_WEB[$_SESSION['bd_usuario']] ?? $_SESSION['bd_usuario'])?></h1>
		<p>Gestiona rutas, hitos, servicios e incidencias. Solo ves lo que el rol <b><?=h($_SESSION['rol'] ?? '-')?></b> tiene permitido.</p>
	</div>
	<div class="acciones">
		<a class="w3-button boton-dorado" href="Consultas.php"><?=icono('buscar')?> Consultas</a>
		<a class="w3-button boton-claro" href="Reportes.php"><?=icono('grafico')?> Reportes</a>
	</div>
</section>

<div class="cifras">
	<div class="cifra"><span class="icono-circulo"><?=icono('mapa')?></span><div><b><?=$totalModulos?></b><span>módulos disponibles</span></div></div>
	<div class="cifra"><span class="icono-circulo"><?=icono('base')?></span><div><b><?=$totalTablas?></b><span>tablas que puedes consultar</span></div></div>
	<div class="cifra"><span class="icono-circulo"><?=icono('ejecutar')?></span><div><b><?=count($procedimientos ?? [])?></b><span>operaciones</span></div></div>
	<div class="cifra"><span class="icono-circulo"><?=icono('ojo')?></span><div><b><?=count($vistas ?? [])?></b><span>vistas</span></div></div>
</div>

<h1 style="margin-top:26px">Módulos</h1>
<p class="ayuda leyenda">Las letras indican tus privilegios en cada tabla:
<span class="priv">I</span> ingresar, <span class="priv">M</span> modificar, <span class="priv">E</span> eliminar. El número gris es la cantidad aproximada de registros.</p>

<?php foreach ($menu ?? [] as $autor => $modulos): ?>
<h2 class="integrante">Desarrollado por <?=h(integrante($autor))?></h2>
<div class="w3-row-padding modulos">
	<?php foreach ($modulos as $modulo => $tablas): ?>
	<div class="w3-col l4 m6 s12">
		<div class="tarjeta">
			<div class="tarjeta-cabecera"><span class="icono-circulo"><?=iconoModulo($modulo)?></span><h3><?=h($modulo)?></h3></div>
			<ul class="w3-ul">
				<?php foreach ($tablas as $t => $info): ?>
				<li>
					<a href="TablaConsultar.php?t=<?=h(urlencode($t))?>"><?=h(Modulos::titulo($t))?></a>
					<span class="cuenta"><?=h($info['filas'])?></span>
					<?php if ($info['insertar']): ?><span class="priv" title="Puede ingresar">I</span><?php endif; ?>
					<?php if ($info['modificar']): ?><span class="priv" title="Puede modificar">M</span><?php endif; ?>
					<?php if ($info['eliminar']): ?><span class="priv" title="Puede eliminar">E</span><?php endif; ?>
				</li>
				<?php endforeach; ?>
			</ul>
		</div>
	</div>
	<?php endforeach; ?>
</div>
<?php endforeach; ?>

<?php
// Operaciones y vistas agrupadas por integrante, igual que los módulos
$porAutor = [];
foreach ($procedimientos ?? [] as $sp => $d) $porAutor[$d[1]]['ops'][$sp] = $d[0];
foreach ($vistas ?? [] as $v => $a) $porAutor[$a]['vistas'][$v] = Modulos::titulo($v);
?>
<h1 style="margin-top:30px">Operaciones y vistas</h1>
<?php if (!$porAutor): ?><p class="ayuda">Tu rol no puede ejecutar operaciones ni consultar vistas.</p><?php endif; ?>
<?php foreach (array_keys(INTEGRANTES) as $autor): if (empty($porAutor[$autor])) continue; ?>
<h2 class="integrante">Desarrollado por <?=h(integrante($autor))?></h2>
<div class="w3-row-padding modulos">
	<?php if (!empty($porAutor[$autor]['ops'])): ?>
	<div class="w3-col l4 m6 s12">
		<div class="tarjeta">
			<div class="tarjeta-cabecera"><span class="icono-circulo"><?=icono('ejecutar')?></span><h3>Operaciones</h3></div>
			<ul class="w3-ul">
				<?php foreach ($porAutor[$autor]['ops'] as $sp => $t): ?>
				<li><a href="Procedimiento.php?p=<?=h($sp)?>"><?=h($t)?></a></li>
				<?php endforeach; ?>
			</ul>
		</div>
	</div>
	<?php endif; ?>
	<?php if (!empty($porAutor[$autor]['vistas'])): ?>
	<div class="w3-col l4 m6 s12">
		<div class="tarjeta">
			<div class="tarjeta-cabecera"><span class="icono-circulo"><?=icono('ojo')?></span><h3>Vistas</h3></div>
			<ul class="w3-ul">
				<?php foreach ($porAutor[$autor]['vistas'] as $v => $t): ?>
				<li><a href="TablaConsultar.php?t=<?=h($v)?>"><?=h($t)?></a></li>
				<?php endforeach; ?>
			</ul>
		</div>
	</div>
	<?php endif; ?>
</div>
<?php endforeach; ?>

<h2 class="integrante"><?=icono('candado')?> Mis privilegios en la base</h2>
<details class="tarjeta w3-padding">
	<summary>Ver mis privilegios (<?=count($permisos ?? [])?> objetos)</summary>
	<table class="w3-table w3-small">
		<?php foreach ($permisos ?? [] as $objeto => $privs): ?>
		<tr><td><code><?=h($objeto === '*' ? BD_NOMBRE . '.*' : $objeto)?></code></td><td><?=h(implode(', ', array_unique($privs)))?></td></tr>
		<?php endforeach; ?>
	</table>
</details>

<?php include(__DIR__ . "/plantilla_fin.php"); ?>
