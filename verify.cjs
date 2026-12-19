const fs=require('fs'),vm=require('vm'),assert=require('assert'),crypto=require('crypto');
const els=new Map(),store=new Map();
const get=(key)=>{if(!els.has(key))els.set(key,{innerHTML:'',open:false,addEventListener(){},classList:{add(){},remove(){}},close(){this.open=false},showModal(){this.open=true},click(){}});return els.get(key)};
const ctx={console,crypto,Intl,URL,atob,structuredClone,Blob,FormData,document:{createElement:()=>({addEventListener(){},click(){}}),body:{appendChild(){}},querySelector:s=>['.daybtn.active','#track-map'].includes(s)?null:get(s),addEventListener(){}},localStorage:{getItem(k){return store.has(k)?store.get(k):null},setItem(k,v){store.set(k,v)},removeItem(k){store.delete(k)}},navigator:{onLine:true},location:{protocol:'file:'},setTimeout(){return 0},clearTimeout(){},setInterval(){return 0},window:{addEventListener(){},scrollTo(){}},confirm(){throw Error('Unexpected consent prompt')}};
vm.createContext(ctx);
const appPath=fs.existsSync('index.html')?'index.html':'incoming-nextstop/production.html';
const html=fs.readFileSync(appPath,'utf8');
const match=html.match(/<script>'use strict';([\s\S]*)<\/script>/);
assert(match,'Inline application script not found');
let script=match[1].replace(/\binit\(\);\s*$/,'');
new vm.Script(script);
vm.runInContext(script,ctx);
vm.runInContext('normalize();initSigs()',ctx);
for(let view of ['dash','plan','track','guide','journal','budget','bookings','kids','members','trips']){
 vm.runInContext('state.view='+JSON.stringify(view)+';render()',ctx);
 assert(get('#main').innerHTML.length>200);
 console.log(view,'OK');
}
vm.runInContext('more()',ctx);
const more=get('#modal-content').innerHTML;
for(const label of ['旅遊軌跡','景點導覽','預訂票券','親子探索','帳號共享','我的旅行'])assert(more.includes(label),`More menu missing ${label}`);
vm.runInContext('sidebar()',ctx);
const mobile=get('#mobile-nav').innerHTML;
for(const label of ['首頁','行程','手帳','記帳','更多'])assert(mobile.includes(label),`Mobile navigation missing ${label}`);
assert(!mobile.includes('軌跡'),'Track should not occupy a primary mobile slot');

vm.runInContext("cloud.user={id:'member',email:'member@example.com'};trip()._cloudOwnerId='owner';trip()._shareRole='viewer';state.view='plan';render()",ctx);
assert(get('#main').innerHTML.includes('僅查看成員'));
assert(get('#main').innerHTML.includes('disabled aria-disabled="true"'));
assert(vm.runInContext('canEditTrip()===false',ctx));
vm.runInContext("trip()._shareRole='editor';render()",ctx);
assert(vm.runInContext('canEditTrip()===true',ctx));
assert(get('#main').innerHTML.includes('共享 · 可共同編輯'));

const sigBefore=vm.runInContext('tripSig(trip())',ctx);
vm.runInContext("trip()._shareRole='viewer'",ctx);
assert.strictEqual(vm.runInContext('tripSig(trip())',ctx),sigBefore,'Permission metadata must not mark trip content as changed');
assert(vm.runInContext("validCloudConfig({url:'https://abcdef.supabase.co',key:'sb_publishable_TEST'})",ctx))
assert(!vm.runInContext("validCloudConfig({url:'https://abcdef.supabase.co',key:'sb_secret_TEST'})",ctx))
assert(!vm.runInContext("validCloudConfig({url:'https://example.com',key:'sb_publishable_TEST'})",ctx))
store.set('nextstop-cloud-cfg',JSON.stringify({url:'https://abcdef.supabase.co',key:'sb_publishable_TEST'}));
vm.runInContext("state.cloudBinding={url:'https://abcdef.supabase.co',userId:'one'};cloud.user={id:'two',email:'two@example.invalid'};cloudSync();",ctx)
assert(vm.runInContext("cloud.status==='error'&&!cloud.busy",ctx))
console.log('Navigation, sharing permissions, cloud key verification, and account binding checks OK.')
