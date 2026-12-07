<?php include(__DIR__ . "/plantilla_inicio.php"); ?>

<p class="migas"><a href="Inicio.php">Inicio</a> › <a href="<?=h($volver)?>"><?=h(Modulos::titulo($tabla))?></a></p>
<h1><?=h($titulo)?></h1>
<p class="ayuda">Los campos con <span style="color:var(--peligro)">*</span> son obligatorios. Las reglas del negocio las valida la base de datos al guardar.</p>

<?php include(__DIR__ . "/mensaje.php"); ?>

<form method="post" action="TablaFormulario.php" class="w3-card formulario" id="frmtabla">
	<div class="formulario-titulo"><span class="icono-circulo"><?=icono($modificando ? 'editar' : 'mas')?></span><h2>Datos del registro</h2></div>
	<?=tokenFormulario()?>
	<input type="hidden" name="t" value="<?=h($tabla)?>">
	<input type="hidden" name="volver" value="<?=h($volver)?>">
	<?php if ($modificando): foreach ($claveOriginal as $k => $v): ?>
	<input type="hidden" name="pk_original[<?=h($k)?>]" value="<?=h($v)?>">
	<?php endforeach; endif; ?>

	<?php
	// Selectores de claves foráneas compuestas: eligen una fila de la tabla
	// referenciada y llenan varias columnas a la vez.
	foreach ($foraneas as $nombreFk => $fk):
		if (count($fk['columnas']) < 2 || !$fk['opciones']) continue;
		$locales = array_keys($fk['columnas']);
	?>
	<div class="selector-fk">
		<label>Elegir <?=h(mb_strtolower(Modulos::etiqueta($fk['tabla'])))?></label>
		<select class="w3-select w3-border llenar-fk">
			<option value="">— seleccionar —</option>
			<?php foreach ($fk['opciones'] as $op):
				$actual = true;
				foreach ($locales as $l) if ((string)($fila[$l] ?? '') !== (string)$op[$l]) $actual = false;
			?>
			<option value="<?=h(json_encode($op, JSON_UNESCAPED_UNICODE))?>" <?=$actual ? 'selected' : ''?>><?=h(implode(' / ', $op))?></option>
			<?php endforeach; ?>
		</select>
	</div>
	<?php endforeach; ?>

	<div class="w3-row-padding campos">
	<?php foreach ($columnas as $c):
		if ($c['auto']) continue;
		$n = $c['nombre'];
		$tipo = tipoInput($c['tipo'], $c['tipo_completo']);
		$valor = $fila[$n] ?? ($modificando ? null : $c['por_defecto']);
		if (is_string($valor) && preg_match("/^'(.*)'$/", $valor, $m)) $valor = $m[1];   // default entre comillas
		if ($valor === 'NULL') $valor = null;
		$esClave = in_array($n, Modulos::OCULTAS);
		$requerido = !$c['nula'] && $c['por_defecto'] === null && $tipo !== 'checkbox' && !($esClave && $modificando);
		// FK simple: lista desplegable con los valores existentes
		$fkSimple = null;
		foreach ($columnaEnFk[$n] ?? [] as $nombreFk) {
			if (count($foraneas[$nombreFk]['columnas']) === 1) $fkSimple = $foraneas[$nombreFk];
		}
	?>
		<div class="w3-col l4 m6 s12 campo">
			<label for="c_<?=h($n)?>">
				<?=h(Modulos::etiqueta($n))?><?=$requerido ? ' <span class="req">*</span>' : ''?>
			</label>
			<?php if ($fkSimple): ?>
				<select name="c[<?=h($n)?>]" id="c_<?=h($n)?>" class="w3-select w3-border" <?=$requerido ? 'required' : ''?>>
					<option value=""><?=$c['nula'] ? '(ninguno)' : '— seleccionar —'?></option>
					<?php $encontrado = false; foreach ($fkSimple['opciones'] as $op): $ov = reset($op); $sel = (string)$valor === (string)$ov; $encontrado = $encontrado || $sel; ?>
					<option value="<?=h($ov)?>" <?=$sel ? 'selected' : ''?>><?=h($ov)?></option>
					<?php endforeach; ?>
					<?php if (!$encontrado && $valor !== null && $valor !== ''): ?>
					<option value="<?=h($valor)?>" selected><?=h($valor)?></option>
					<?php endif; ?>
				</select>
			<?php elseif ($tipo === 'checkbox'): ?>
				<p><input type="checkbox" name="c[<?=h($n)?>]" id="c_<?=h($n)?>" value="1" class="w3-check" <?=$valor ? 'checked' : ''?>> Sí</p>
			<?php elseif ($esClave): ?>
				<input type="password" name="c[<?=h($n)?>]" id="c_<?=h($n)?>" class="w3-input w3-border" autocomplete="new-password"
				       <?=$requerido ? 'required' : ''?> placeholder="<?=$modificando ? 'Dejar vacío para no cambiarla' : ''?>">
			<?php elseif ($tipo === 'text' && ($c['largo'] ?? 0) > 255): ?>
				<textarea name="c[<?=h($n)?>]" id="c_<?=h($n)?>" class="w3-input w3-border" rows="3"
				          maxlength="<?=h($c['largo'])?>" <?=$requerido ? 'required' : ''?>><?=h($valor)?></textarea>
			<?php else: ?>
				<input type="<?=$tipo?>" name="c[<?=h($n)?>]" id="c_<?=h($n)?>" class="w3-input w3-border"
				       value="<?=h(valorInput($valor, $tipo))?>"
				       <?=$tipo === 'number' ? 'step="' . pasoInput($c['tipo_completo']) . '"' : ''?>
				       <?=$tipo === 'time' ? 'step="60"' : ''?>
				       <?=$c['largo'] && $tipo === 'text' ? 'maxlength="' . h($c['largo']) . '"' : ''?>
				       <?=$requerido ? 'required' : ''?>>
			<?php endif; ?>
			<?php if ($c['nula']): ?><small class="ayuda">Opcional</small><?php endif; ?>
		</div>
	<?php endforeach; ?>
	</div>

	<div class="botonera">
		<a class="w3-button boton-claro" href="<?=h($volver)?>"><?=icono('volver')?> Cancelar</a>
		<button class="w3-button boton-primario"><?=icono('check')?> <?=$modificando ? 'GUARDAR CAMBIOS' : 'INGRESAR'?></button>
	</div>
</form>

<?php include(__DIR__ . "/plantilla_fin.php"); ?>
