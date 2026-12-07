<?php include(__DIR__ . "/plantilla_inicio.php"); ?>

<p class="migas"><a href="Inicio.php">Inicio</a> ›
	<a href="TablaConsultar.php?t=<?=h(urlencode($tablaRelacionada))?>"><?=h(Modulos::titulo($tablaRelacionada))?></a></p>
<h1><?=h($titulo)?></h1>

<?php include(__DIR__ . "/mensaje.php"); ?>

<?php if ($parametros): ?>
<form method="post" action="Procedimiento.php" class="w3-card formulario">
	<div class="formulario-titulo"><span class="icono-circulo"><?=icono('ejecutar')?></span><h2>Datos de la operación</h2></div>
	<?=tokenFormulario()?>
	<input type="hidden" name="p" value="<?=h($nombre)?>">
	<div class="w3-row-padding campos">
	<?php foreach ($parametros as $p):
		if ($p['modo'] !== 'IN') continue;
		$n = $p['nombre'];
		$tipo = tipoInput($p['tipo'], strtolower($p['tipo']) === 'tinyint' && stripos($p['tipo_completo'], 'tinyint(1)') !== false ? 'tinyint(1)' : $p['tipo_completo']);
		// BOOLEAN aparece como tinyint en information_schema
		if (strtolower($p['tipo']) === 'tinyint' && stripos($n, 'libre') !== false) $tipo = 'checkbox';
		$sugerencias = $tipo === 'text' ? $manejador->sugerencias($n) : [];
		$v = $valores[$n] ?? '';
	?>
		<div class="w3-col l4 m6 s12 campo">
			<label for="v_<?=h($n)?>"><?=h(Modulos::etiqueta($n))?></label>
			<?php if ($tipo === 'checkbox'): ?>
				<p><input type="checkbox" name="v[<?=h($n)?>]" id="v_<?=h($n)?>" value="1" class="w3-check" <?=$v ? 'checked' : ''?>> Sí</p>
			<?php elseif ($n === 'p_clave'): ?>
				<input type="password" name="v[<?=h($n)?>]" id="v_<?=h($n)?>" class="w3-input w3-border" autocomplete="new-password">
			<?php else: ?>
				<input type="<?=$tipo?>" name="v[<?=h($n)?>]" id="v_<?=h($n)?>" class="w3-input w3-border" value="<?=h($v)?>"
				       <?=$tipo === 'number' ? 'step="' . pasoInput($p['tipo_completo']) . '"' : ''?>
				       <?=$p['largo'] && $tipo === 'text' ? 'maxlength="' . h($p['largo']) . '"' : ''?>
				       <?=$sugerencias ? 'list="l_' . h($n) . '"' : ''?>>
				<?php if ($sugerencias): ?>
				<datalist id="l_<?=h($n)?>"><?php foreach ($sugerencias as $s): ?><option value="<?=h($s)?>"><?php endforeach; ?></datalist>
				<?php endif; ?>
			<?php endif; ?>
		</div>
	<?php endforeach; ?>
	</div>
	<div class="botonera">
		<a class="w3-button boton-claro" href="TablaConsultar.php?t=<?=h(urlencode($tablaRelacionada))?>"><?=icono('volver')?> Volver</a>
		<button class="w3-button boton-primario"><?=icono('ejecutar')?> EJECUTAR</button>
	</div>
</form>
<?php elseif (!$msgError): ?>
<form method="post" action="Procedimiento.php" class="w3-card formulario w3-padding"><?=tokenFormulario()?><input type="hidden" name="p" value="<?=h($nombre)?>">
	<p>Esta operación no necesita datos.</p>
	<p><button class="w3-button boton-primario"><?=icono('ejecutar')?> EJECUTAR</button></p></form>
<?php endif; ?>

<?php if (!empty($resultado['filas'])): ?>
<h2>Resultado (<?=count($resultado['filas'])?> filas)</h2>
<div class="marco-tabla">
<table class="w3-table-all tabla-datos">
	<tr><?php foreach (array_keys($resultado['filas'][0]) as $c): ?><th><?=h(Modulos::etiqueta($c))?></th><?php endforeach; ?></tr>
	<?php foreach ($resultado['filas'] as $f): ?>
	<tr><?php foreach ($f as $col => $v): ?><td><?=formatoCelda($v, $col)?></td><?php endforeach; ?></tr>
	<?php endforeach; ?>
</table>
</div>
<?php endif; ?>

<?php include(__DIR__ . "/plantilla_fin.php"); ?>
