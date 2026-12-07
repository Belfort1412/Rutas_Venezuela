// Interacciones de la interfaz (jQuery). No contiene reglas de negocio.
$(function () {

	// Mostrar u ocultar la búsqueda avanzada
	$('#btnAvanzada').on('click', function () {
		$('#avanzada').prop('hidden', function (i, v) { return !v; });
	});

	// Agregar una condición a la búsqueda avanzada (copia la última y limpia valores)
	$('#btnAgregar').on('click', function () {
		var filas = $('#condiciones .condicion');
		var nueva = filas.last().clone();
		var i = filas.length;
		nueva.find('select, input').each(function () {
			this.name = this.name.replace(/f\[\d+\]/, 'f[' + i + ']');
			if (this.tagName === 'INPUT') this.value = '';
		});
		nueva.find('select').first().val('');
		$('#condiciones').append(nueva);
		actualizarOperadores();
	});

	// Quitar una condición (si es la única, solo se limpia)
	$('#condiciones').on('click', '.quitar', function () {
		var filas = $('#condiciones .condicion');
		var fila = $(this).closest('.condicion');
		if (filas.length > 1) fila.remove();
		else { fila.find('input').val(''); fila.find('select').first().val(''); }
	});

	// El segundo valor solo se usa con "entre"; "vacío" no necesita valor
	function actualizarOperadores() {
		$('#condiciones .condicion').each(function () {
			var op = $(this).find('.operador').val();
			$(this).find('.valor2').toggle(op === 'entre');
			$(this).find('.valor').toggle(op !== 'vacio' && op !== 'no_vacio');
		});
	}
	$('#condiciones').on('change', '.operador', actualizarOperadores);
	actualizarOperadores();

	// Mensajes: botón para cerrarlos; los de éxito se cierran solos a los 5 segundos
	$('.cerrar-mensaje').on('click', function () { $(this).closest('.mensaje').fadeOut(200); });
	setTimeout(function () { $('.mensaje-ok').fadeOut(400); }, 5000);

	// Volver arriba en páginas largas
	var $arriba = $('<button type="button" class="volver-arriba no-imprimir" title="Volver arriba">↑</button>').appendTo('body');
	$(window).on('scroll', function () { $arriba.toggle($(window).scrollTop() > 400); });
	$arriba.on('click', function () { $('html, body').animate({ scrollTop: 0 }, 300); });

	// Confirmar antes de eliminar
	$('.frm-borrar').on('submit', function () {
		return confirm('¿Eliminar este registro? La base puede rechazarlo si otras filas dependen de él.');
	});

	// Selector de clave foránea compuesta: llena varias columnas a la vez
	$('.llenar-fk').on('change', function () {
		if (!this.value) return;
		var valores = JSON.parse(this.value);
		$.each(valores, function (columna, valor) {
			$('[name="c[' + columna + ']"]').val(valor);
		});
	});
});
