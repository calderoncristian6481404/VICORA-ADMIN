# Incorporar y administrar comercios

CONTROL FISCAL ARCA ya existía; esta revisión agrega la bandeja y la ficha
completa, sin crear otro motor de emisión. La autorización viene del servidor.

## Preparación global, una sola vez y bajo autorización

Revisar e instalar el contrato SQL privado coordinado del PR fiscal61, con sus
comprobaciones de catálogo y reversión. Verificar el trabajador gestionado, sus
credenciales restringidas, tareas de renovación, respaldo externo/restauración,
política firmada y autorización de lecturas. No copiarlos ni reinstalarlos si ya
están correctos. No se cambia ese servidor ni Supabase durante este desarrollo.

En Datos del representante VICORA registrar el CUIT auténtico, razón social y
fuente oficial pública revisados por el titular. El formulario no autoriza una
representación ni cambia la identidad del certificado. Requiere sesión vigente,
permiso administrativo, confirmación, versión actual y deja auditoría. Si falta el
contrato o el dato, los clientes ven NO VERIFICADO; no se usa un valor de prueba.

## Por cada comercio

1. El cliente guarda sus datos y envía la solicitud desde su propia cuenta.
2. En la bandeja abrir la ficha. Consultar su origen actual, datos faltantes y
   declaración. Revisar la constancia tributaria y el alcance estándar admitido.
3. Registrar revisión, observaciones o rechazo con motivo y confirmación. Para una
   representación pendiente, indicarlo expresamente. No cambiar el estado comercial
   BORRADOR/SOLICITADA para simular etapas: la presentación deriva de evidencia.
4. El representante acepta la designación en ARCA y vincula su computador fiscal.
   Es una gestión humana en ARCA, no un cambio técnico en Contabo por cliente.
5. Con la constancia auténtica revisada, seleccionar los pares de factura/nota A,
   B o C que correspondan y registrar la aprobación auditada existente. No elegir
   tipos para evitar un rechazo fiscal. No aprobar con información incompleta.
6. El trabajador existente materializa la identidad pendiente desde la solicitud,
   comprueba representación/punto/tipos/numeración/certificado/respaldo, y publica
   la generación firmada individual sólo tras sus comprobaciones. No reserva ni
   emite durante el alta. La aprobación administrativa no sustituye esa evidencia.
7. Consultar la finalización y la disponibilidad en el servicio real. Un indicador
   desconocido o desactualizado no significa PASS. No anunciar el alta antes de
   sus confirmaciones; no aprobar otros emisores durante las pruebas.

Si una solicitud cambia, su hash/revisión deja de corresponder y requiere nueva
revisión. Una observación o rechazo revoca su aprobación pendiente. No se retira
una suspensión sin autorización. El cliente conserva el estado y las observaciones
sin obtener acceso a datos de otros negocios.

## Respaldo y recuperación

El respaldo gestionado existente incorpora los nuevos enlaces de ops_scope.
Puede ser necesario esperar su siguiente captura externa/restauración antes de
la primera verificación. Si el trabajo queda REVIEW_REQUIRED, comprobar su causa
y volver a solicitar la comprobación desde ADMIN con la revisión vigente; no
alterar el recibo, saltar la barrera ni editar archivos del servidor por comercio.

Un conflicto o numeración incierta requiere conciliación; este flujo no reenvía
emisiones ni reinicia secuencias. No borrar solicitudes/auditoría para recuperarse.
No se ha demostrado aquí la instalación alojada de estos contratos nuevos.

## Vencimientos e indicadores

Se conservan los módulos de solicitudes, facturas/NC por período, infraestructura,
respaldo, incidencias, conciliaciones y auditoría existentes. Política interna
90días/renovación15días antes: la firma y las condiciones se verifican en el
trabajador, no se extienden por marcar una casilla. Certificados y plazos ARCA son
independientes. Las suscripciones vencidas bloquean nuevas operaciones; la consulta
y los documentos históricos siguen el contrato de acceso vigente.

## Límites del piloto y regímenes

C cuenta con evidencia productiva del primer comercio piloto aportada por el titular.
A/B y sus notas están implementadas y probadas en aislamiento, no acreditadas en
producción para un responsable inscripto real. Preparar ese segundo piloto sólo
con identidad, representación y operación legítima autorizadas.

El alcance revisado es doméstico, PES, concepto productos, IVA estándar y NC total
asociada al original. No ofrecer como admitidos exportación E, FCE, M, CAEA,
regímenes especiales, moneda extranjera, percepciones/tributos adicionales,
servicios fuera del concepto soportado ni NC parcial sin una revisión específica.

## Notificaciones y publicación

Se implementa seguimiento dentro de Cuenta → Facturación electrónica, actualizado
mientras está abierto; no se envía correo real. ADMIN tiene comunicaciones, pero
no se acreditó un servicio de email transaccional fiscal configurado: no se inventa
uno ni se envían mensajes durante pruebas. Las alertas no son permisos.

Publicar sólo tras CI y aprobación. Revertir el merge para retirar la interfaz y
el script SQL revisado para retirar los contratos nuevos, conservando los datos.
No fusionar, desplegar, suspender al comercio piloto ni emitir como parte de esta entrega.
