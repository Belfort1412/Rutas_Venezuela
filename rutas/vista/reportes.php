<?php include(__DIR__ . "/plantilla_inicio.php"); ?>

<h1><?=h($titulo)?></h1>
<p class="ayuda"><?=h($introduccion)?></p>

<?php foreach ($porAutor as $autor => $reportes): ?>
<h2 class="integrante">Desarrollados por <?=h(integrante($autor))?></h2>
<div class="fila-tarjetas">
	<?php foreach ($reportes as $id => $r): ?>
	<div class="tarjeta tarjeta-reporte">
		<div><span class="icono-circulo"><?=icono($clase === 'Consultas' ? 'buscar' : 'grafico')?></span>
			<span class="etiqueta" style="float:right"><?=h($r['historia'])?></span></div>
		<h3><a href="<?=h($pagina)?>?r=<?=h($id)?>"><?=h($r['titulo'])?></a></h3>
		<span class="ayuda"><?=icono('persona')?> Para: <?=h($r['dirigido'])?></span>
		<p><?=h($r['proposito'])?></p>
		<div><a class="w3-button boton-primario" href="<?=h($pagina)?>?r=<?=h($id)?>"><?=icono('ejecutar')?> Abrir</a></div>
	</div>
	<?php endforeach; ?>
</div>
<?php endforeach; ?>

<?php include(__DIR__ . "/plantilla_fin.php"); ?>
