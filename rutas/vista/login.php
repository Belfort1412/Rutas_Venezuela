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
		<p class="ayuda">Entra con la cuenta de la base de datos de tu perfil.</p>
		<?php $msgError = true; $msgEncabezado = false; $msg = $error; include(__DIR__ . "/mensaje.php"); ?>
		<div class="campo">
			<label for="usuario">Perfil</label>
			<select name="usuario" id="usuario" class="w3-select">
				<?php foreach (CUENTAS_WEB as $cuenta => $descripcion): ?>
				<option value="<?=h($cuenta)?>" <?=($_POST['usuario'] ?? '') === $cuenta ? 'selected' : ''?>>
					<?=h($descripcion)?> (<?=h($cuenta)?>)
				</option>
				<?php endforeach; ?>
			</select>
		</div>
		<div class="campo">
			<label for="clave">Clave</label>
			<input type="password" name="clave" id="clave" class="w3-input" required autofocus>
		</div>
		<p><button class="w3-button boton-primario w3-block w3-padding"><?=icono('candado')?> ENTRAR</button></p>
		<p class="ayuda">Lo que puedes ver y hacer depende de los privilegios del rol de esa cuenta en MariaDB.</p>
	</form>
</div>

<?php include(__DIR__ . "/plantilla_fin.php"); ?>
