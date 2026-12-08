<?php $titulo = "Iniciar sesión"; include(__DIR__ . "/plantilla_inicio.php"); ?>

<div class="login">
	<div class="login-lado">
		<div class="marca"><span class="logo"><?=icono('montana')?></span> <span>Rutas<b>Venezuela</b></span></div>
		<h2>Descubre Venezuela, ruta por ruta</h2>
		<p class="ayuda">Plataforma de rutas turísticas, hitos, servicios y experiencias del país.</p>
		<ul>
			<li><span class="icono-circulo"><?=icono('mapa')?></span> Rutas fijas y dinámicas con sus paradas</li>
			<li><span class="icono-circulo"><?=icono('bolsa')?></span> Servicios y promociones de comercios locales</li>
			<li><span class="icono-circulo"><?=icono('alerta')?></span> Reporte y seguimiento de incidencias</li>
		</ul>
	</div>
	<form method="post" action="Login.php" class="login-form">
		<h2>Iniciar sesión</h2>
		<p class="ayuda">Entra con tu identificador (cédula, RTN o RIF) y tu contraseña.</p>
		<?php $msgError = true; $msgEncabezado = false; $msg = $error; include(__DIR__ . "/mensaje.php"); ?>
		<?php /* [Autor: Carlos Belfort] HU-53: login por actor. Cada bloque data-tipo se muestra según el tipo elegido. */ ?>
		<div class="campo">
			<label for="tipo">Entrar como</label>
			<select name="tipo" id="tipo" class="w3-select">
				<?php foreach (ACTORES as $t => $a): ?>
				<option value="<?=h($t)?>" <?=$tipo === $t ? 'selected' : ''?>><?=h($a[0])?></option>
				<?php endforeach; ?>
				<option value="admin" <?=$tipo === 'admin' ? 'selected' : ''?>>Administrador (cuenta de la base)</option>
			</select>
		</div>

		<div data-tipo="visitante">
			<div class="campo">
				<label for="id1_visitante"><?=h(ACTORES['visitante'][3][0])?></label>
				<select name="id1" id="id1_visitante" class="w3-select">
					<?php foreach (['cédula', 'pasaporte'] as $d): ?>
					<option value="<?=h($d)?>" <?=($_POST['id1'] ?? '') === $d ? 'selected' : ''?>><?=h(ucfirst($d))?></option>
					<?php endforeach; ?>
				</select>
			</div>
			<div class="campo">
				<label for="id2_visitante"><?=h(ACTORES['visitante'][3][1])?></label>
				<input name="id2" id="id2_visitante" class="w3-input" required value="<?=h($tipo === 'visitante' ? ($_POST['id2'] ?? '') : '')?>">
			</div>
		</div>

		<div data-tipo="guia">
			<div class="campo">
				<label for="id1_guia"><?=h(ACTORES['guia'][3][0])?></label>
				<input name="id1" id="id1_guia" class="w3-input" required placeholder="RTN-10450" value="<?=h($tipo === 'guia' ? ($_POST['id1'] ?? '') : '')?>">
			</div>
			<div class="campo">
				<label for="id2_guia"><?=h(ACTORES['guia'][3][1])?></label>
				<input name="id2" id="id2_guia" class="w3-input" required placeholder="LIC-DIS-201800" value="<?=h($tipo === 'guia' ? ($_POST['id2'] ?? '') : '')?>">
			</div>
		</div>

		<?php foreach (['comercio', 'institucion'] as $t): ?>
		<div data-tipo="<?=$t?>">
			<div class="campo">
				<label for="id1_<?=$t?>"><?=h(ACTORES[$t][3][0])?></label>
				<input name="id1" id="id1_<?=$t?>" class="w3-input" required placeholder="J-12345678-9" value="<?=h($tipo === $t ? ($_POST['id1'] ?? '') : '')?>">
			</div>
		</div>
		<?php endforeach; ?>

		<div data-tipo="admin">
			<div class="campo">
				<label for="usuario">Cuenta de la base de datos</label>
				<select name="usuario" id="usuario" class="w3-select">
					<?php foreach (CUENTAS_WEB as $cuenta => $descripcion): ?>
					<option value="<?=h($cuenta)?>" <?=($_POST['usuario'] ?? '') === $cuenta ? 'selected' : ''?>>
						<?=h($descripcion)?> (<?=h($cuenta)?>)
					</option>
					<?php endforeach; ?>
				</select>
			</div>
		</div>

		<div class="campo">
			<label for="clave">Contraseña</label>
			<input type="password" name="clave" id="clave" class="w3-input" required>
		</div>
		<p><button class="w3-button boton-primario w3-block w3-padding"><?=icono('candado')?> ENTRAR</button></p>
		<p class="ayuda">La base de datos verifica tu contraseña y te da los permisos del rol de tu tipo de usuario.</p>
		<script>
		// Muestra solo los campos del tipo elegido; los ocultos se desactivan para que no se envíen.
		$(function () {
			function mostrar() {
				var t = $('#tipo').val();
				$('[data-tipo]').each(function () {
					var visible = $(this).data('tipo') === t;
					$(this).toggle(visible).find('input, select').prop('disabled', !visible);
				});
			}
			$('#tipo').on('change', mostrar);
			mostrar();
		});
		</script>
	</form>
</div>

<?php include(__DIR__ . "/plantilla_fin.php"); ?>
