<?php if (!empty($msg)): ?>
<div class="w3-panel <?= !empty($msgError) ? 'w3-pale-red w3-leftbar w3-border-red' : 'w3-pale-green w3-leftbar w3-border-green' ?> mensaje <?= empty($msgError) ? 'mensaje-ok' : '' ?>">
	<?=icono(!empty($msgError) ? 'alerta' : 'check')?>
	<p><?= !empty($msgError) && ($msgEncabezado ?? true) ? '<b>La base de datos rechazó la operación.</b><br>' : '' ?><?=h($msg)?></p>
	<button type="button" class="cerrar-mensaje" title="Cerrar"><?=icono('x')?></button>
</div>
<?php endif; ?>
