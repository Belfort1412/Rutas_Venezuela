<?php include(__DIR__ . "/plantilla_inicio.php"); ?>

<p class="migas no-imprimir"><a href="<?=h($listado)?>"><?=h($clase === 'Consultas' ? 'Consultas' : 'Reportes')?></a></p>

<form method="get" action="<?=h($pagina)?>" class="w3-card buscador no-imprimir">
	<div class="formulario-titulo" style="padding:0 8px 10px"><span class="icono-circulo"><?=icono('filtro')?></span><h2>Filtros</h2></div>
	<input type="hidden" name="r" value="<?=h($id)?>">
	<input type="hidden" name="generar" value="1">
	<div class="w3-row-padding">
	<?php foreach ($reporte['filtros'] as $nombre => $def): ?>
		<div class="w3-col l3 m4 s12 campo">
			<label><?=h($def['etiqueta'])?></label>
			<?php if ($def['tipo'] === 'select'): ?>
			<select name="f[<?=h($nombre)?>]" class="w3-select">
				<option value=""><?=h($def['todos'] ?? '(todos)')?></option>
				<?php foreach ($clase::opciones($def) as $v => $t): ?>
				<option value="<?=h($v)?>" <?=(string)$filtros[$nombre] === (string)$v ? 'selected' : ''?>><?=h($t)?></option>
				<?php endforeach; ?>
			</select>
			<?php elseif ($def['tipo'] === 'number'): ?>
			<input type="text" inputmode="numeric" maxlength="6" oninput="this.value = this.value.replace(/[^0-9]/g, '')"
			       name="f[<?=h($nombre)?>]" value="<?=h($filtros[$nombre])?>" class="w3-input">
			<?php elseif ($def['tipo'] === 'decimal'): ?>
			<input type="text" inputmode="decimal" maxlength="12" oninput="this.value = this.value.replace(/[^0-9.-]/g, '')"
			       name="f[<?=h($nombre)?>]" value="<?=h($filtros[$nombre])?>" class="w3-input">
			<?php else: ?>
			<input type="<?=h($def['tipo'])?>" name="f[<?=h($nombre)?>]" value="<?=h($filtros[$nombre])?>" class="w3-input">
			<?php endif; ?>
		</div>
	<?php endforeach; ?>
	</div>
	<p class="w3-padding" style="margin:0">
		<button class="w3-button boton-primario"><?=icono('ejecutar')?> GENERAR</button>
		<?php if ($secciones !== null): ?>
		<button type="button" class="w3-button boton-claro" onclick="window.print()"><?=icono('imprimir')?> Imprimir / PDF</button>
		<?php endif; ?>
	</p>
</form>

<?php include(__DIR__ . "/mensaje.php"); ?>

<div class="reporte w3-card">
	<h1><span class="icono-circulo"><?=icono($clase === 'Consultas' ? 'buscar' : 'grafico')?></span> <?=h($reporte['titulo'])?></h1>
	<div class="reporte-meta">
		<?=h($reporte['proposito'])?><br>
		Dirigido a: <?=h($reporte['dirigido'])?> · <?=h($reporte['historia'])?> ·
		Desarrollado por: <b><?=h(integrante($reporte['autor']))?></b><br>
		<?php if ($secciones !== null): ?>
		Generado: <?=h(date('d/m/Y H:i'))?> por la cuenta <code><?=h($_SESSION['bd_usuario'])?></code><br>
		Filtros: <?=h($aplicados ? implode(' · ', $aplicados) : 'ninguno')?>
		<?php endif; ?>
	</div>

	<?php if ($secciones === null && !$msgError): ?>
		<p class="ayuda">Elige los filtros y presiona GENERAR.</p>
	<?php endif; ?>

	<?php foreach ($secciones ?? [] as $i => $s): ?>
		<h2><?=h($s['titulo'])?>
			<a class="w3-button w3-small boton-claro no-imprimir"
			   href="<?=h(url($pagina, ['r' => $id, 'f' => $filtros, 'csv' => $i]))?>"><?=icono('descargar')?> CSV</a></h2>

		<?php if (!$s['filas']): ?>
			<div class="sin-resultados"><?=icono('buscar')?><b>No se encontraron resultados</b><span>Prueba con otros filtros.</span></div>
		<?php else: ?>

			<?php if (!empty($s['grafico'])):
				[$colEtiqueta, $colValor] = $s['grafico'];
				$max = max(array_map(fn($f) => (float)$f[$colValor], $s['filas'])) ?: 1;
			?>
			<table class="w3-table grafico">
				<?php foreach (array_slice($s['filas'], 0, 20) as $f): ?>
				<tr>
					<td style="width:30%"><?=h($f[$colEtiqueta])?></td>
					<td><div class="barra-grafico" style="width:<?=round(100 * (float)$f[$colValor] / $max)?>%"></div></td>
					<td style="width:60px" class="w3-right-align"><?=h($f[$colValor])?></td>
				</tr>
				<?php endforeach; ?>
			</table>
			<?php endif; ?>

			<div class="marco-tabla">
			<table class="w3-table-all tabla-datos">
				<tr><?php foreach ($s['filas'][0] as $c => $v0): ?><th class="<?=is_numeric($v0) ? 'num' : ''?>"><?=h(Modulos::etiqueta($c))?></th><?php endforeach; ?></tr>
				<?php foreach ($s['filas'] as $f): ?>
				<tr><?php foreach ($f as $col => $v): ?><td class="<?=is_numeric($v) ? 'num' : ''?>"><?=formatoCelda($v, $col)?></td><?php endforeach; ?></tr>
				<?php endforeach; ?>
			</table>
			</div>
			<p class="ayuda"><?=count($s['filas'])?> registros. <?=h($s['nota'] ?? '')?></p>
		<?php endif; ?>
	<?php endforeach; ?>
</div>

<?php include(__DIR__ . "/plantilla_fin.php"); ?>
