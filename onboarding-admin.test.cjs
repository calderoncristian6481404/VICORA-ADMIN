const {test}=require('node:test'),assert=require('node:assert/strict'),{missing}=require('./onboarding-admin');
const complete={cuit_emisor:'20000000001',condicion_iva:'RI',punto_venta:4,razon_social:'SINTÉTICO',domicilio_fiscal:'SINTÉTICO',ingresos_brutos:'Exento',inicio_actividades:'2020-01-01',representacion:'DELEGADA',declara_responsabilidad:true,estado:'SOLICITADA'};
test('complete submitted request is eligible only for review, not enabled',()=>assert.deepEqual(missing(complete),[]));
test('pending tax advice and incomplete drafts cannot pass review',()=>{assert(missing({...complete,ingresos_brutos:'Pendiente de asesoramiento'}).length);assert(missing({...complete,estado:'BORRADOR'}).length);for(const k of Object.keys(complete))assert(missing({...complete,[k]:null}).length,k);});
