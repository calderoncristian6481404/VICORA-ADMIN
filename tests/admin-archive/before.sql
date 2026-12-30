\set ON_ERROR_STOP on
SET ROLE authenticated;
SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',false);
DO $$ DECLARE resumen jsonb; BEGIN
 resumen:=public.vicora_admin_resumen();
 IF (resumen->>'negocios')::int<>6 OR (resumen->>'vencidas')::int<>4 OR (resumen->>'pruebas')::int<>2 OR (resumen->>'pagos_mes')::int<>6 OR (resumen->>'importe_mes')::numeric<>2100 THEN RAISE EXCEPTION 'Unexpected dashboard totals: %',resumen; END IF;
 IF jsonb_array_length(public.vicora_admin_negocios())<>6 OR jsonb_array_length(public.vicora_admin_historial_pagos())<>6 OR jsonb_array_length(public.vicora_admin_listar_avisos())<>6 OR jsonb_array_length(public.vicora_admin_listar_avisos_aumento('00000000-0000-0000-0000-000000000010'))<>6 OR jsonb_array_length(public.vicora_admin_listar_comunicaciones())<>6 OR (SELECT count(*) FROM public.vicora_admin_listar_comprobantes())<>6 THEN RAISE EXCEPTION 'Unexpected administrative list counts'; END IF;
 
END $$;
SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000002',false);
DO $$ BEGIN
 BEGIN PERFORM public.vicora_admin_resumen(); RAISE EXCEPTION 'Non-admin succeeded' USING ERRCODE='XX000'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
 BEGIN PERFORM public.vicora_admin_negocios(); RAISE EXCEPTION 'Non-admin succeeded' USING ERRCODE='XX000'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;
RESET ROLE;
DO $$ BEGIN
 IF (SELECT count(*) FROM public.negocios)<>6 OR (SELECT count(*) FROM public.pagos)<>6 OR (SELECT count(*) FROM public.suscripciones)<>6 OR (SELECT count(*) FROM public.negocios WHERE estado='INACTIVO')<>4 THEN RAISE EXCEPTION 'Underlying records changed'; END IF;
END $$;
