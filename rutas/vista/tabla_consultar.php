<?php include(__DIR__ . "/plantilla_inicio.php"); ?>

<div class="encabezado-tabla">
	<div>
		<p class="migas"><a href="Inicio.php">Inicio</a> › <?=h($modulo)?></p>
		<h1 class="titulo-tabla"><span class="icono-circulo"><?=$esVista ? icono('ojo') : iconoModulo($modulo)?></span> <?=h($titulo)?> <?= $esVista ? '<span class="etiqueta">vista</span>' : '' ?></h1>
		<?php if ($autor): ?><p class="ayuda autor"><?=icono('persona')?> Desarrollado por <?=h(integrante($autor))?></p><?php endif; ?>
	</div>
	<div class="acciones-tabla no-imprimir">
		<?php if ($puedeInsertar): ?>
			<a class="w3-button boton-primario" href="<?=h(url('TablaFormulario.php', ['t' => $tabla, 'volver' => $urlActual]))?>"><?=icono('mas')?> INGRESAR</a>
		<?php endif; ?>
		<?php foreach ($procedimientos as $sp => $t): ?>
			<a class="w3-button boton-secundario" href="Procedimiento.php?p=<?=h($sp)?>"><?=icono('ejecutar')?> <?=h($t)?></a>
		<?php endforeach; ?>
		<a class="w3-button boton-claro" href="<?=h(url('TablaConsultar.php', $base + ['exportar' => 1]))?>"><?=icono('descargar')?> Exportar CSV</a>
	</div>
</div>

<?php include(__DIR__ . "/mensaje.php"); ?>

<!-- Búsqueda rápida y avanzada -->
<form method="get" action="TablaConsultar.php" class="w3-card buscador no-imprimir" id="frmbuscar">
	<input type="hidden" name="t" value="<?=h($tabla)?>">
	<input type="hidden" name="orden" value="<?=h($opciones['orden'])?>">
	<input type="hidden" name="dir" value="<?=h($opciones['dir'])?>">
	<div class="fila-busqueda">
		<div class="caja-busqueda"><?=icono('buscar')?>
		<input type="search" name="q" value="<?=h($opciones['q'])?>" class="w3-input"
		       placeholder="Buscar en todas las columnas..."></div>
		<select name="por_pagina" class="w3-select w3-border" title="Filas por página" onchange="this.form.submit()">
			<?php foreach (FILAS_POR_PAGINA as $n): ?>
			<option value="<?=$n?>" <?=$n == $datos['por_pagina'] ? 'selected' : ''?>><?=$n?> por página</option>
			<?php endforeach; ?>
		</select>
		<button class="w3-button boton-primario"><?=icono('buscar')?> BUSCAR</button>
		<button type="button" class="w3-button boton-claro" id="btnAvanzada"><?=icono('filtro')?> Búsqueda avanzada <?= $filtros ? '(' . count($filtros) . ')' : '' ?></button>
		<?php if ($opciones['q'] !== '' || $filtros): ?>
		<a class="w3-button" href="<?=h(url('TablaConsultar.php', ['t' => $tabla]))?>">Limpiar</a>
		<?php endif; ?>
	</div>

	<div id="avanzada" class="avanzada" <?= $filtros ? '' : 'hidden' ?>>
		<p>Mostrar filas que cumplan
			<select name="union" class="w3-border">
				<option value="AND" <?=$opciones['union'] !== 'OR' ? 'selected' : ''?>>todas</option>
				<option value="OR" <?=$opciones['union'] === 'OR' ? 'selected' : ''?>>cualquiera</option>
			</select>
			de estas condiciones:</p>
		<div id="condiciones">
			<?php
			$lista = $filtros ?: [['col' => '', 'op' => 'contiene', 'v' => '', 'v2' => '']];
			foreach ($lista as $i => $f): ?>
			<div class="condicion">
				<select name="f[<?=$i?>][col]" class="w3-border">
					<option value="">(columna)</option>
					<?php foreach ($columnas as $c): ?>
					<option value="<?=h($c['nombre'])?>" <?=($f['col'] ?? '') === $c['nombre'] ? 'selected' : ''?>><?=h(Modulos::etiqueta($c['nombre']))?></option>
					<?php endforeach; ?>
				</select>
				<select name="f[<?=$i?>][op]" class="w3-border operador">
					<?php foreach (ManejadorTabla::OPERADORES as $k => $t): ?>
					<option value="<?=$k?>" <?=($f['op'] ?? '') === $k ? 'selected' : ''?>><?=h($t)?></option>
					<?php endforeach; ?>
				</select>
				<input name="f[<?=$i?>][v]" value="<?=h($f['v'] ?? '')?>" class="w3-border valor" placeholder="valor">
				<input name="f[<?=$i?>][v2]" value="<?=h($f['v2'] ?? '')?>" class="w3-border valor2" placeholder="y">
				<button type="button" class="w3-button quitar" title="Quitar condición">✕</button>
			</div>
			<?php endforeach; ?>
		</div>
		<button type="button" class="w3-button boton-secundario w3-small" id="btnAgregar"><?=icono('mas')?> Condición</button>
	</div>
</form>

<?php
$desde = $datos['total'] ? ($datos['pagina'] - 1) * $datos['por_pagina'] + 1 : 0;
$hasta = min($datos['total'], $datos['pagina'] * $datos['por_pagina']);
?>
<p class="resumen">Mostrando <?=$desde?>–<?=$hasta?> de <b><?=$datos['total']?></b> registros
	<?= $opciones['orden'] ? ' · ordenado por ' . h(Modulos::etiqueta($opciones['orden'])) . ($opciones['dir'] === 'desc' ? ' (descendente)' : ' (ascendente)') : '' ?></p>

<div class="marco-tabla">
<table class="w3-table-all w3-hoverable tabla-datos">
	<thead>
	<tr>
		<?php foreach ($columnas as $c):
			$activa = $opciones['orden'] === $c['nombre'];
			$dir = $activa && $opciones['dir'] === 'asc' ? 'desc' : 'asc';
			$flecha = $activa ? ($opciones['dir'] === 'desc' ? ' ▼' : ' ▲') : '';
		?>
		<th class="<?=$c['pk'] ? 'pk' : ''?> <?=$activa ? 'ordenada' : ''?>">
			<a href="<?=h(url('TablaConsultar.php', ['orden' => $c['nombre'], 'dir' => $dir, 'pagina' => 1] + $base))?>"
			   title="Ordenar por <?=h($c['nombre'])?>"><?=h(Modulos::etiqueta($c['nombre']))?><?=$flecha?></a>
		</th>
		<?php endforeach; ?>
		<?php if ($puedeModificar || $puedeEliminar): ?><th class="no-imprimir">Acciones</th><?php endif; ?>
	</tr>
	</thead>
	<tbody>
	<?php if (!$datos['filas']): ?>
		<tr><td colspan="<?=count($columnas) + 1?>" class="sin-resultados">
			<?=icono('buscar')?><b>No se encontraron resultados</b>
			<?php if ($opciones['q'] !== '' || $filtros): ?>
			<span>Prueba con otras palabras o quita algunas condiciones.</span>
			<a class="w3-button boton-secundario w3-small" href="<?=h(url('TablaConsultar.php', ['t' => $tabla]))?>"><?=icono('x')?> Limpiar búsqueda</a>
			<?php else: ?><span>Esta tabla todavía no tiene registros.</span><?php endif; ?>
		</td></tr>
	<?php endif; ?>
	<?php foreach ($datos['filas'] as $p => $fila):
		$clave = [];
		foreach ($pk as $k) $clave[$k] = $fila[$k] ?? null;
	?>
	<tr>
		<?php foreach ($columnas as $c): $v = $fila[$c['nombre']]; ?>
		<td class="<?=in_array($c['tipo'], ['int','decimal','smallint','tinyint','bigint','float','double']) && stripos($c['tipo_completo'], 'tinyint(1)') !== 0 ? 'num' : ''?>">
			<?=formatoCelda($v, $c['nombre'], $c['tipo_completo'], 120)?>
		</td>
		<?php endforeach; ?>
		<?php if ($puedeModificar || $puedeEliminar): ?>
		<td class="acciones no-imprimir">
			<?php if ($puedeModificar): ?>
			<a class="w3-button w3-small boton-secundario"
			   href="<?=h(url('TablaFormulario.php', ['t' => $tabla, 'pk' => $clave, 'volver' => $urlActual]))?>" title="Modificar"><?=icono('editar')?></a>
			<?php endif; ?>
			<?php if ($puedeEliminar): ?>
			<form method="post" action="TablaConsultar.php?t=<?=h(urlencode($tabla))?>" class="frm-borrar">
				<?=tokenFormulario()?>
				<input type="hidden" name="borrar" value="1">
				<input type="hidden" name="volver" value="<?=h($urlActual)?>">
				<?php foreach ($clave as $k => $v): ?>
				<input type="hidden" name="pk[<?=h($k)?>]" value="<?=h($v)?>">
				<?php endforeach; ?>
				<button class="w3-button w3-small boton-peligro" title="Eliminar"><?=icono('borrar')?></button>
			</form>
			<?php endif; ?>
		</td>
		<?php endif; ?>
	</tr>
	<?php endforeach; ?>
	</tbody>
</table>
</div>

<!-- Paginado -->
<?php if ($datos['paginas'] > 1):
	$pag = $datos['pagina'];
	$ultima = $datos['paginas'];
	$numeros = array_unique(array_filter([1, $pag - 2, $pag - 1, $pag, $pag + 1, $pag + 2, $ultima], fn($n) => $n >= 1 && $n <= $ultima));
	sort($numeros);
?>
<div class="w3-center w3-padding-16 no-imprimir">
	<div class="paginado">
		<a href="<?=h(url('TablaConsultar.php', $base + ['pagina' => max(1, $pag - 1)]))?>" class="w3-bar-item w3-button <?=$pag == 1 ? 'w3-disabled' : ''?>">« Anterior</a>
		<?php $anterior = 0; foreach ($numeros as $n): ?>
			<?php if ($n - $anterior > 1): ?><span class="w3-bar-item">…</span><?php endif; ?>
			<a href="<?=h(url('TablaConsultar.php', $base + ['pagina' => $n]))?>" class="w3-bar-item w3-button <?=$n == $pag ? 'activa' : ''?>"><?=$n?></a>
		<?php $anterior = $n; endforeach; ?>
		<a href="<?=h(url('TablaConsultar.php', $base + ['pagina' => min($ultima, $pag + 1)]))?>" class="w3-bar-item w3-button <?=$pag == $ultima ? 'w3-disabled' : ''?>">Siguiente »</a>
	</div>
</div>
<?php endif; ?>

<?php include(__DIR__ . "/plantilla_fin.php"); ?>
