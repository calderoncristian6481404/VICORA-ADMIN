-- Excluir negocios inactivos/archivados de las consultas operativas de ADMIN.
-- No elimina filas, no altera la facturación fiscal ni agrega permisos.
BEGIN;
CREATE OR REPLACE FUNCTION public.vicora_admin_historial_pagos()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE v_resultado jsonb;
BEGIN
 IF public.vicora_es_admin() IS DISTINCT FROM true THEN
   RAISE EXCEPTION 'Acceso administrativo no autorizado' USING ERRCODE='42501';
 END IF;
 SELECT coalesce(jsonb_agg(jsonb_build_object(
  'id_pago',p.id_pago,'id_suscripcion',p.id_suscripcion,'id_negocio',p.id_negocio,
  'negocio',n.nombre,'fecha_pago',p.fecha_pago,'importe',p.importe,'moneda',p.moneda,
  'metodo',p.metodo,'estado',p.estado,'referencia',p.referencia_externa,
  'periodo_desde',p.periodo_desde,'periodo_hasta',p.periodo_hasta,'proveedor',p.proveedor
 ) ORDER BY p.fecha_registro DESC),'[]'::jsonb) INTO v_resultado
 FROM public.pagos p JOIN public.negocios n ON n.id_negocio=p.id_negocio AND n.estado='ACTIVO';
 RETURN v_resultado;
END;
$function$;

CREATE OR REPLACE FUNCTION public.vicora_admin_listar_avisos()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_resultado jsonb;
BEGIN
  IF auth.uid() IS NULL
     OR COALESCE(public.vicora_es_admin(), false) IS NOT TRUE THEN
    RAISE EXCEPTION 'Acceso no autorizado';
  END IF;

  SELECT COALESCE(
    jsonb_agg(
      jsonb_build_object(
        'id_aviso', a.id_aviso,
        'id_negocio', a.id_negocio,
        'negocio', n.nombre,
        'id_suscripcion', a.id_suscripcion,
        'tipo_aviso', a.tipo_aviso,
        'fecha_aviso', a.fecha_aviso,
        'estado', a.estado,
        'observaciones', a.observaciones
      )
      ORDER BY a.fecha_aviso DESC
    ),
    '[]'::jsonb
  )
  INTO v_resultado
  FROM public.avisos_whatsapp a
  JOIN public.negocios n
    ON n.id_negocio = a.id_negocio AND n.estado='ACTIVO';

  RETURN v_resultado;
END;
$function$;

CREATE OR REPLACE FUNCTION public.vicora_admin_listar_avisos_aumento(p_id_aumento uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_resultado jsonb;
BEGIN
  IF (SELECT public.vicora_es_admin()) IS DISTINCT FROM true THEN
    RAISE EXCEPTION 'Acceso administrativo no autorizado'
      USING ERRCODE = '42501';
  END IF;

  SELECT COALESCE(
    jsonb_agg(
      jsonb_build_object(
        'id_negocio', a.id_negocio,
        'fecha_aviso', a.fecha_aviso,
        'observaciones', a.observaciones
      )
    ),
    '[]'::jsonb
  )
  INTO v_resultado
  FROM public.vicora_avisos_aumento a
  JOIN public.negocios n ON n.id_negocio=a.id_negocio AND n.estado='ACTIVO'
  WHERE a.id_aumento = p_id_aumento;

  RETURN v_resultado;
END;
$function$;

CREATE OR REPLACE FUNCTION public.vicora_admin_listar_comprobantes()
 RETURNS SETOF vicora_solicitudes_pago
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 IF public.vicora_es_admin() IS DISTINCT FROM true THEN
  RAISE EXCEPTION 'Acceso administrativo no autorizado' USING ERRCODE='42501';
 END IF;
 RETURN QUERY SELECT s.* FROM public.vicora_solicitudes_pago s
 JOIN public.negocios n ON n.id_negocio=s.id_negocio AND n.estado='ACTIVO'
 WHERE s.estado='PENDIENTE' ORDER BY s.fecha_solicitud DESC;
END;
$function$;

CREATE OR REPLACE FUNCTION public.vicora_admin_listar_comunicaciones()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
 if auth.uid() is null or public.vicora_es_admin() is distinct from true then
  raise exception 'Acceso administrativo requerido';
 end if;
 return coalesce((
  select jsonb_agg(to_jsonb(t) order by t.creado_en desc,t.negocio)
  from (
   select c.id_comunicacion,c.asunto,c.mensaje,c.creado_en,
          d.id_destinatario,d.id_negocio,d.negocio,d.responsable,d.telefono,d.enviado_en
   from public.vicora_comunicaciones c
   join public.vicora_comunicacion_destinatarios d on d.id_comunicacion=c.id_comunicacion
   join public.negocios n on n.id_negocio=d.id_negocio and n.estado='ACTIVO'
   order by c.creado_en desc
   limit 5000
  ) t
 ),'[]'::jsonb);
end; $function$;

CREATE OR REPLACE FUNCTION public.vicora_admin_negocios()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_hoy date := (now() AT TIME ZONE 'America/Argentina/Buenos_Aires')::date;
  v_resultado jsonb;
BEGIN
  IF (SELECT public.vicora_es_admin()) IS DISTINCT FROM true THEN
    RAISE EXCEPTION 'Acceso administrativo no autorizado'
    USING ERRCODE = '42501';
  END IF;

  SELECT coalesce(jsonb_agg(jsonb_build_object(
    'id_negocio', n.id_negocio,
    'nombre', n.nombre,
    'responsable', n.responsable,
    'telefono', n.telefono,
    'email', n.email,
    'estado', n.estado,
    'creado_en', n.creado_en,

    'suscripcion', CASE
      WHEN s.id_suscripcion IS NULL THEN NULL
      ELSE jsonb_build_object(
        'id_suscripcion', s.id_suscripcion,

        -- Identificadores necesarios para avisos de precios
        'id_plan', s.id_plan,
        'id_sistema', s.id_sistema,

        'estado', s.estado,
        'estado_vigente', CASE
          WHEN s.estado = 'SUSPENDIDA' THEN 'SUSPENDIDA'
          WHEN s.estado = 'ACTIVA'
            AND (s.proximo_vencimiento IS NULL
                 OR s.proximo_vencimiento <= v_hoy)
            THEN 'VENCIDA'
          WHEN s.estado = 'PRUEBA'
            AND (s.fecha_fin_prueba IS NULL
                 OR s.fecha_fin_prueba <= v_hoy)
            THEN 'VENCIDA'
          ELSE s.estado
        END,
        'modalidad_pago', s.modalidad_pago,
        'vencimiento', CASE
          WHEN s.estado = 'PRUEBA'
            THEN s.fecha_fin_prueba
          ELSE s.proximo_vencimiento
        END,
        'plan', p.nombre,
        'sistema', si.nombre
      )
    END
  ) ORDER BY n.creado_en DESC), '[]'::jsonb)
  INTO v_resultado

  FROM public.negocios n

  LEFT JOIN LATERAL (
    SELECT sub.*
    FROM public.suscripciones sub
    WHERE sub.id_negocio = n.id_negocio
    ORDER BY sub.fecha_actualizacion DESC,
             sub.id_suscripcion DESC
    LIMIT 1
  ) s ON true

  LEFT JOIN public.planes p
    ON p.id_plan = s.id_plan
   AND p.id_sistema = s.id_sistema

  LEFT JOIN public.sistemas si
    ON si.id_sistema = s.id_sistema
  WHERE n.estado = 'ACTIVO';

  RETURN v_resultado;
END;
$function$;

CREATE OR REPLACE FUNCTION public.vicora_admin_resumen()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_hoy date := (now() AT TIME ZONE 'America/Argentina/Buenos_Aires')::date;
  v_resultado jsonb;
BEGIN
  IF (SELECT public.vicora_es_admin()) IS DISTINCT FROM true THEN
    RAISE EXCEPTION 'Acceso administrativo no autorizado' USING ERRCODE = '42501';
  END IF;

  SELECT jsonb_build_object(
    'fecha_consulta', v_hoy,
    'negocios', (SELECT count(*) FROM public.negocios WHERE estado = 'ACTIVO'),
    'activas', (SELECT count(*) FROM public.suscripciones s JOIN public.negocios n ON n.id_negocio=s.id_negocio AND n.estado='ACTIVO'
                WHERE s.estado = 'ACTIVA' AND s.proximo_vencimiento > v_hoy),
    'pruebas', (SELECT count(*) FROM public.suscripciones s JOIN public.negocios n ON n.id_negocio=s.id_negocio AND n.estado='ACTIVO'
                WHERE s.estado = 'PRUEBA' AND s.fecha_fin_prueba > v_hoy),
    'vencidas', (SELECT count(*) FROM public.suscripciones s JOIN public.negocios n ON n.id_negocio=s.id_negocio AND n.estado='ACTIVO'
                 WHERE (s.estado = 'ACTIVA' AND (s.proximo_vencimiento IS NULL OR s.proximo_vencimiento <= v_hoy))
                    OR (s.estado = 'PRUEBA' AND (s.fecha_fin_prueba IS NULL OR s.fecha_fin_prueba <= v_hoy))
                    OR s.estado = 'VENCIDA'),
    'suspendidas', (SELECT count(*) FROM public.suscripciones s JOIN public.negocios n ON n.id_negocio=s.id_negocio AND n.estado='ACTIVO' WHERE s.estado = 'SUSPENDIDA'),
    'proximos_7_dias', (SELECT count(*) FROM public.suscripciones s JOIN public.negocios n ON n.id_negocio=s.id_negocio AND n.estado='ACTIVO'
                        WHERE (s.estado = 'ACTIVA' AND s.proximo_vencimiento > v_hoy AND s.proximo_vencimiento <= v_hoy + 7)
                           OR (s.estado = 'PRUEBA' AND s.fecha_fin_prueba > v_hoy AND s.fecha_fin_prueba <= v_hoy + 7)),
    'pagos_mes', (SELECT count(*) FROM public.pagos p JOIN public.negocios n ON n.id_negocio=p.id_negocio AND n.estado='ACTIVO'
                  WHERE p.fecha_pago >= date_trunc('month', v_hoy::timestamp)::date
                    AND p.fecha_pago < (date_trunc('month', v_hoy::timestamp) + interval '1 month')::date
                    AND upper(coalesce(p.estado,'')) IN ('APROBADO','ACREDITADO','PAGADO','CONFIRMADO','APPROVED')),
    'importe_mes', (SELECT coalesce(sum(p.importe),0) FROM public.pagos p JOIN public.negocios n ON n.id_negocio=p.id_negocio AND n.estado='ACTIVO'
                    WHERE p.fecha_pago >= date_trunc('month', v_hoy::timestamp)::date
                      AND p.fecha_pago < (date_trunc('month', v_hoy::timestamp) + interval '1 month')::date
                      AND upper(coalesce(p.estado,'')) IN ('APROBADO','ACREDITADO','PAGADO','CONFIRMADO','APPROVED'))
  ) INTO v_resultado;
  RETURN v_resultado;
END;
$function$;
COMMIT;
