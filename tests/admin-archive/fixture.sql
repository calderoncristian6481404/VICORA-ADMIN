\set ON_ERROR_STOP on
CREATE ROLE anon NOLOGIN;
CREATE ROLE authenticated NOLOGIN;
CREATE ROLE service_role NOLOGIN;
CREATE SCHEMA auth;
CREATE FUNCTION auth.uid() RETURNS uuid LANGUAGE sql STABLE AS $$ SELECT nullif(current_setting('request.jwt.claim.sub',true),'')::uuid $$;
GRANT USAGE ON SCHEMA auth TO authenticated;
CREATE FUNCTION public.vicora_es_admin() RETURNS boolean LANGUAGE sql STABLE AS $$ SELECT auth.uid()='00000000-0000-0000-0000-000000000001'::uuid $$;
CREATE TABLE public.negocios(id_negocio text primary key,nombre text,responsable text,telefono text,email text,estado text,creado_en timestamptz default now());
CREATE TABLE public.suscripciones(id_suscripcion text primary key,id_negocio text,id_plan text,id_sistema text,estado text,fecha_inicio_prueba date,fecha_fin_prueba date,proximo_vencimiento date,modalidad_pago text,fecha_actualizacion timestamptz default now());
CREATE TABLE public.sistemas(id_sistema text primary key,nombre text);
CREATE TABLE public.planes(id_plan text,id_sistema text,nombre text);
CREATE TABLE public.pagos(id_pago text,id_suscripcion text,id_negocio text,fecha_pago date,importe numeric,moneda text,metodo text,estado text,referencia_externa text,periodo_desde date,periodo_hasta date,proveedor text,fecha_registro timestamptz default now());
CREATE TABLE public.avisos_whatsapp(id_aviso text,id_negocio text,id_suscripcion text,tipo_aviso text,fecha_aviso timestamptz default now(),estado text,observaciones text);
CREATE TABLE public.vicora_avisos_aumento(id_negocio text,id_aumento uuid,fecha_aviso timestamptz default now(),observaciones text);
CREATE TABLE public.vicora_solicitudes_pago(id_solicitud text,id_negocio text,estado text,fecha_solicitud timestamptz default now());
CREATE TABLE public.vicora_comunicaciones(id_comunicacion text,asunto text,mensaje text,creado_en timestamptz default now());
CREATE TABLE public.vicora_comunicacion_destinatarios(id_destinatario text,id_comunicacion text,id_negocio text,negocio text,responsable text,telefono text,enviado_en timestamptz);
INSERT INTO public.negocios(id_negocio,nombre,estado)
SELECT 'T'||i,'Prueba '||i,CASE WHEN i<=4 THEN 'INACTIVO' ELSE 'ACTIVO' END FROM generate_series(1,6)i;
INSERT INTO public.suscripciones(id_suscripcion,id_negocio,id_plan,id_sistema,estado,fecha_inicio_prueba,fecha_fin_prueba)
SELECT 'S'||i,'T'||i,'P','SITE','PRUEBA',current_date-15,CASE WHEN i<=4 THEN current_date-7 ELSE current_date+6 END FROM generate_series(1,6)i;
INSERT INTO public.sistemas VALUES('SITE','Test');
INSERT INTO public.planes VALUES('P','SITE','Test');
INSERT INTO public.pagos(id_pago,id_negocio,fecha_pago,importe,estado) SELECT 'P'||i,'T'||i,(now() AT TIME ZONE 'America/Argentina/Buenos_Aires')::date,i*100,'CONFIRMADO' FROM generate_series(1,6)i;
INSERT INTO public.avisos_whatsapp(id_aviso,id_negocio,estado) SELECT 'A'||i,'T'||i,'ENVIADO' FROM generate_series(1,6)i;
INSERT INTO public.vicora_avisos_aumento(id_negocio,id_aumento) SELECT 'T'||i,'00000000-0000-0000-0000-000000000010'::uuid FROM generate_series(1,6)i;
INSERT INTO public.vicora_solicitudes_pago(id_solicitud,id_negocio,estado) SELECT 'P'||i,'T'||i,'PENDIENTE' FROM generate_series(1,6)i;
INSERT INTO public.vicora_comunicaciones(id_comunicacion,asunto,mensaje) VALUES('C','Test','Test');
INSERT INTO public.vicora_comunicacion_destinatarios(id_destinatario,id_comunicacion,id_negocio,negocio) SELECT 'D'||i,'C','T'||i,'Prueba '||i FROM generate_series(1,6)i;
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
 FROM public.pagos p LEFT JOIN public.negocios n ON n.id_negocio=p.id_negocio;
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
    ON n.id_negocio = a.id_negocio;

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
    ON si.id_sistema = s.id_sistema;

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
    'negocios', (SELECT count(*) FROM public.negocios),
    'activas', (SELECT count(*) FROM public.suscripciones s
                WHERE s.estado = 'ACTIVA' AND s.proximo_vencimiento > v_hoy),
    'pruebas', (SELECT count(*) FROM public.suscripciones s
                WHERE s.estado = 'PRUEBA' AND s.fecha_fin_prueba > v_hoy),
    'vencidas', (SELECT count(*) FROM public.suscripciones s
                 WHERE (s.estado = 'ACTIVA' AND (s.proximo_vencimiento IS NULL OR s.proximo_vencimiento <= v_hoy))
                    OR (s.estado = 'PRUEBA' AND (s.fecha_fin_prueba IS NULL OR s.fecha_fin_prueba <= v_hoy))
                    OR s.estado = 'VENCIDA'),
    'suspendidas', (SELECT count(*) FROM public.suscripciones s WHERE s.estado = 'SUSPENDIDA'),
    'proximos_7_dias', (SELECT count(*) FROM public.suscripciones s
                        WHERE (s.estado = 'ACTIVA' AND s.proximo_vencimiento > v_hoy AND s.proximo_vencimiento <= v_hoy + 7)
                           OR (s.estado = 'PRUEBA' AND s.fecha_fin_prueba > v_hoy AND s.fecha_fin_prueba <= v_hoy + 7)),
    'pagos_mes', (SELECT count(*) FROM public.pagos p
                  WHERE p.fecha_pago >= date_trunc('month', v_hoy::timestamp)::date
                    AND p.fecha_pago < (date_trunc('month', v_hoy::timestamp) + interval '1 month')::date
                    AND upper(coalesce(p.estado,'')) IN ('APROBADO','ACREDITADO','PAGADO','CONFIRMADO','APPROVED')),
    'importe_mes', (SELECT coalesce(sum(p.importe),0) FROM public.pagos p
                    WHERE p.fecha_pago >= date_trunc('month', v_hoy::timestamp)::date
                      AND p.fecha_pago < (date_trunc('month', v_hoy::timestamp) + interval '1 month')::date
                      AND upper(coalesce(p.estado,'')) IN ('APROBADO','ACREDITADO','PAGADO','CONFIRMADO','APPROVED'))
  ) INTO v_resultado;
  RETURN v_resultado;
END;
$function$;
REVOKE ALL ON FUNCTION public.vicora_admin_historial_pagos() FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.vicora_admin_historial_pagos() TO authenticated,service_role;
REVOKE ALL ON FUNCTION public.vicora_admin_listar_avisos() FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.vicora_admin_listar_avisos() TO authenticated,service_role;
REVOKE ALL ON FUNCTION public.vicora_admin_listar_avisos_aumento(uuid) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.vicora_admin_listar_avisos_aumento(uuid) TO authenticated,service_role;
REVOKE ALL ON FUNCTION public.vicora_admin_listar_comprobantes() FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.vicora_admin_listar_comprobantes() TO authenticated,service_role;
REVOKE ALL ON FUNCTION public.vicora_admin_listar_comunicaciones() FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.vicora_admin_listar_comunicaciones() TO authenticated,service_role;
REVOKE ALL ON FUNCTION public.vicora_admin_negocios() FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.vicora_admin_negocios() TO authenticated,service_role;
REVOKE ALL ON FUNCTION public.vicora_admin_resumen() FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.vicora_admin_resumen() TO authenticated,service_role;
