# Perfumes Salazar · QA de cliente y administración

**Rama evaluada** `main` del proyecto FlutterFlow `perfumes-salazar-i0yn4x`. La exportación web compiló y se ejecutó en Chrome con las dos cuentas de prueba. El código del panel guardado en Studio coincide con el código usado para la comprobación. La revisión del proyecto recuperada después del guardado fue `ddb4de43c075c11e58eba9cf76be7e31eef6702f8f93a3dc973e13559393818f`.

**Resultado de entrega.** Se verificaron ambos roles, el catálogo y la preparación de la compra contra el Firebase del proyecto. El servicio que debe recibir el pedido impide certificar ventas reales de punta a punta.

## Pruebas con Firebase del proyecto

| Recorrido | Resultado observado |
| --- | --- |
| Inicio de sesión por correo | Firebase Authentication aceptó ambas cuentas. Perfil mostró el acceso administrativo únicamente a la cuenta administradora. Al abrir la ruta del panel directamente como cliente, la app mostró el mensaje de acceso reservado. |
| Idioma y sesión | Se cambió el perfil cliente a inglés, se recargó la app y se verificó que el idioma persistió. Al terminar se restauró español y se cerró la sesión de prueba. |
| Catálogo y detalle | El catálogo mostró tres perfumes. Se abrió el filtro, se aplicó una búsqueda sin coincidencias y se comprobó el contador en cero. La búsqueda por Chanel abrió su ficha, con categoría, precio, presentación y disponibilidad. La galería permitió avanzar y retroceder. La ficha probada tenía una fotografía real. |
| Favoritos | Se añadió Sauvage desde el catálogo. Se comprobó el alta en Firestore y en Favoritos. Tras recargar la página siguieron presentes la sesión y el producto. Se retiró y se verificó en Firestore que la selección volvió a su estado original. |
| Carrito | La cuenta ya tenía un Chanel N°5 de 100 ml por ₡79.500. El aumento de una a dos unidades llegó a Firestore. Se restauró una unidad y se verificó en el servidor. Al cancelar la confirmación de retiro se conservó la línea. Un código de promoción inexistente fue rechazado. |
| Confirmación de compra | Se probó la validación de entrega y pago pendientes. Domicilio presentó el campo de dirección. Con retiro en tienda y efectivo se habilitó el envío. La comprobación previa al envío, HTTP OPTIONS de `crearPedido`, devolvió 404. No se generó una orden comercial. |
| Historial | La cuenta cliente abrió Mis pedidos y obtuvo el estado vacío. No se pudo verificar la recepción de un pedido nuevo en ese entorno. |
| Dashboard | Se verificaron las cuatro métricas, la navegación inferior y la apertura de los formularios de alta de producto y promoción. Se comprobó el filtro de agotados, los tres filtros de pedidos, los cuatro de promociones y el acceso a categorías. Los formularios reales se cerraron sin crear registros. |

Una sesión nueva de Test Mode compiló el proyecto y abrió el panel actualizado con la cuenta administradora. En el momento de la captura había tres productos activos, uno agotado, cero pedidos pendientes y cero promociones activas.

![Dashboard conectado al Firebase del proyecto en FlutterFlow](evidencias/panel-flutterflow-qa.jpg)

## Prueba integrada en Firebase Emulator Suite

En Chrome se inició la compra como invitado, se abrió la ficha, se eligió la presentación y se inició sesión como cliente. Se confirmó el pedido con retiro y efectivo. Se tomó el identificador devuelto por el servicio y se comprobó en Mis pedidos. En una segunda sesión, el administrador abrió **ese mismo pedido** desde el panel y lo pasó a confirmado, en preparación y entregado. La primera sesión mostró la entrega en el historial del cliente.

En una prueba adicional se actualizó el precio del producto y de su presentación en el emulador. Favoritos mostró el cambio de ₡68.500 a ₡69.000 mientras la pantalla seguía abierta. Se restauró el precio de la muestra.

También pasaron las pruebas de integración que cubren carrito mixto, descuento solo en líneas elegibles, cupón vencido, dirección obligatoria para envío, SINPE Móvil, cancelación y devolución de la reserva, entrega sin doble descuento de existencias y solicitudes concurrentes. Una prueba de widget abrió el catálogo visual de FlutterFlow antes de escribir una consulta y terminó sin excepción.

Estas capturas corresponden a datos de demostración en un viewport de 390 × 844 píxeles.

![Panel con indicadores y últimos pedidos](evidencias/panel-administracion-qa.png)

![Productos, búsqueda, existencias y presentaciones](evidencias/gestion-productos-qa.png)

## Cambios verificados

- El panel toma el nombre del perfil y calcula los indicadores a partir de pedidos, productos y promociones. Los atajos abren sus formularios y un toque en un pedido reciente abre su detalle.
- La navegación agrupa Panel, Productos, Pedidos, Promociones y Más. Productos permite buscar por nombre o marca y filtrar existencias y visibilidad. Se ajustaron el espacio reservado para el estado de cada pedido y el contraste del filtro seleccionado en móvil.
- El estado de búsqueda de `CatLogo` quedó inicializado en el constructor visual. El filtro interpreta su valor inicial como una consulta vacía. Favoritos muestra el singular cuando hay un solo perfume.

## Pendientes de producción

1. **Servicio de pedidos.** Las rutas de `crearPedido`, `avanzarPedido` y `cancelarPedido` que usa la aplicación en `us-central1` respondieron HTTP 404. La petición previa del navegador para crear el pedido también devolvió 404. El equipo con acceso al proyecto de Google Cloud debe verificar el despliegue y la región de [las tres funciones](../firebase/functions/index.js), o corregir la URL del cliente si las funciones ya se sirven en otra ubicación. Luego corresponde repetir una creación y su seguimiento con las cuentas de prueba.
2. **Reglas de Firestore.** Studio presenta dos avisos relativos al despliegue y a permisos amplios. La configuración exportada permite operaciones públicas en colecciones como pedidos. Se comprobó una versión más restrictiva en el emulador. La cuenta de Google disponible para la comprobación recibió HTTP 403 al leer el conjunto de reglas publicado y carece de permisos para desplegar funciones o reglas. El propietario debe comparar las [reglas verificadas](../firebase/firestore.rules) con el conjunto publicado antes de aplicar cambios. El rol administrador de la app gobierna su interfaz y sus operaciones comerciales.
3. **Alcance de QA.** La prueba cubre la aplicación web con dimensiones móviles. El envío de correo de recuperación, el inicio con Google en dispositivos físicos, la entrega externa por WhatsApp y las compras reales quedan fuera de los resultados aprobados. Los cambios de inventario derivados de un pedido se probaron en el emulador.
