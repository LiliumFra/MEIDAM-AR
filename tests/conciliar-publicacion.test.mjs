import {test} from 'node:test';
import assert from 'node:assert/strict';
import {reconcilePublication as check} from '../examples/conciliar-publicacion.mjs';
const origin={publisher:'origen.example',id:'A-1'};
const response=(method,status,state,extra={})=>({method,status,body:{origin,status:state,...extra}});
test('202 y ausencia de respuesta ordenan consultar, no republicar',()=>{
 assert.equal(check(origin,response('POST',202,'received')),'consultar_estado');
 assert.equal(check(origin,null),'consultar_estado');
 assert.equal(check(origin,response('POST',202,'published',{url:'https://copia.example/1'})),'respuesta_no_verificable');
 assert.equal(check(origin,response('POST',200,'received')),'respuesta_no_verificable');
});
test('la consulta distingue los seis estados del receptor',()=>{
 const cases={received:'aun_no_publicado',held:'aun_no_publicado',published:'publicado',withdrawn:'retirado',rejected:'no_publicado_revisar',failed:'no_publicado_revisar'};
 for (const [name,want] of Object.entries(cases)) assert.equal(check(origin,response('GET',200,name,{url:'https://copia.example/1'})),want);
});
test('404, límite de frecuencia y discrepancia no autorizan un nuevo POST',()=>{
 assert.equal(check(origin,response('GET',404)),'no_encontrado_revisar');
 assert.equal(check(origin,response('GET',429)),'esperar_retry_after');
 assert.equal(check(origin,response('GET',200,'published',{url:'https://copia.example/1',origin:{...origin,id:'B-1'}})),'respuesta_no_verificable');
 assert.equal(check(origin,response('GET',200,'published')),'respuesta_no_verificable');
 assert.equal(check(origin,response('GET',200,'indefinido')),'respuesta_no_verificable');
});
