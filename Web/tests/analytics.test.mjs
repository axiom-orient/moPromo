import test from 'node:test';
import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
import vm from 'node:vm';
const source=await readFile(new URL('../promotion-analytics.js',import.meta.url),'utf8');
function browser({hidden=false,gpc=false,dnt=null,debug=false}={}) {
 const requests=[],listeners=new Map(),failures=[];
 const document={currentScript:{dataset:{promotionProduct:'notes',promotionEndpoint:'/v1/ad-events',promotionEnvironment:'production'}},
  visibilityState:hidden?'hidden':'visible',addEventListener:(name,fn)=>listeners.set(name,fn)};
 Object.defineProperty(document,'cookie',{get(){throw Error('cookie access');},set(){throw Error('cookie write');}});
 const window={addEventListener:(name,fn)=>listeners.set(name,fn),dispatchEvent:e=>failures.push(e)};
 const context={document,window,navigator:{globalPrivacyControl:gpc,doNotTrack:dnt},
  location:{origin:'https://publisher.example',search:debug?'?mp_debug=1&private=never-send':''},URL,URLSearchParams,
  CustomEvent:class{constructor(type,options){this.type=type;this.detail=options.detail;}},
  fetch:(url,options)=>{requests.push({url,options,body:JSON.parse(options.body)});return Promise.resolve({ok:true});}};
 Object.defineProperty(context,'localStorage',{get(){throw Error('storage access');}});
 vm.runInNewContext(source,context);
 return {requests,listeners,document,failures};
}
test('browser counts a visible document once and trusted Store intent without blocking the original link',()=>{
 const b=browser({hidden:true,debug:true});assert.equal(b.requests.length,0);
 b.document.visibilityState='visible';b.listeners.get('visibilitychange')();b.listeners.get('pageshow')();
 assert.equal(b.requests.length,1);
 const link={href:'https://apps.apple.com/app/id123456789'};
 b.listeners.get('click')({isTrusted:false,target:{closest:()=>link}});assert.equal(b.requests.length,1);
 b.listeners.get('click')({isTrusted:true,defaultPrevented:false,target:{closest:()=>link}});
 assert.equal(b.requests.length,2);assert.equal(link.href,'https://apps.apple.com/app/id123456789');
 for(const r of b.requests){
  assert.equal(r.options.credentials,'omit');assert.equal(r.options.redirect,'error');assert.equal(r.options.referrerPolicy,'no-referrer');
  assert.equal(r.options.keepalive,true);assert.equal(r.body.environment,'debug');
  assert.ok(!JSON.stringify(r.body).includes('private'));assert.ok(!JSON.stringify(r.body).includes('https:'));
 }
 assert.equal(b.requests[0].body.name,'web_view');assert.equal(b.requests[1].body.name,'store_click');
});
test('GPC/DNT and non-Store destinations produce no unwanted collection',()=>{
 for(const options of [{gpc:true},{dnt:'1'},{dnt:'yes'}]){
  const b=browser(options);assert.equal(b.requests.length,0);
  b.listeners.get('click')({isTrusted:true,target:{closest:()=>({href:'https://apps.apple.com/app/id1'})}});
  assert.equal(b.requests.length,0);
 }
 const b=browser();
 for(const href of ['https://apps.apple.com.attacker.example/','javascript:alert(1)','https://user@apps.apple.com/app/id1']){
  b.listeners.get('click')({isTrusted:true,target:{closest:()=>({href})}});
 }
 assert.equal(b.requests.length,1);
});
