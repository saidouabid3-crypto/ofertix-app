import {test} from 'node:test';
import assert from 'node:assert/strict';
import {cleanLink,normalize,selectOffers} from '../website/assets/catalog.mjs';
const es={name:'OPPO Reno 13 Pro',store:'OPPO',brand:'OPPO',countryCode:'es',availableCountries:['es'],currency:'EUR',normalizedCurrency:'EUR',publicVisible:true,visibleToUsers:true,admissionStatus:'approved',status:'active',isExpired:false,affiliateUrl:'https://example.com/reno',newPrice:100,priceAccuracy:'estimated'};
test('matches exact market, search words and never returns estimated prices',()=>{
  assert.deepEqual(selectOffers([es],'es','reno pró'),[{name:es.name,store:es.store,link:es.affiliateUrl}]);
  assert.deepEqual(selectOffers([es],'es','cafetera'),[]);
  assert.deepEqual(selectOffers([es],'us',''),[]);
});
test('rejects mismatched provenance, expired listings, pending offers, and rentals',()=>{
  for(const changes of [{currency:'USD'},{normalizedCurrency:'GBP'},{availableCountries:[]},{publicVisible:false},{visibleToUsers:false},{admissionStatus:'pending'},{isExpired:true},{pricePeriod:'month'},{priceType:'monthly'},{store:'REVEL'},{pickupOnly:true}]) {
    assert.deepEqual(selectOffers([{...es,...changes}],'es',''),[],JSON.stringify(changes));
  }
});
test('United States cannot inherit euro listings',()=>{
  const us={...es,countryCode:'us',availableCountries:['us'],currency:'USD',normalizedCurrency:'USD'};
  assert.equal(selectOffers([es,us],'us','').length,1);
});
test('deduplicates offers, normalizes accents, rejects unsafe retailer links',()=>{
  assert.equal(selectOffers([es,{...es}],'es','').length,1);
  assert.equal(normalize('Café  –  مُنتَج'),'cafe منتج');
  for(const x of ['javascript:alert(1)','http://example.com','https://127.0.0.1/','https://a.localhost','https://u:p@example.com','https://example.com:444/']) assert.equal(cleanLink(x),null);
});
test('global listings need explicit destination, and digital credits stay out',()=>{
  const global={...es,countryCode:'global',availableCountries:['es'],isExplicitlyGlobal:true,shipsTo:['es']};
  assert.equal(selectOffers([global],'es','').length,1);
  assert.deepEqual(selectOffers([{...global,shipsTo:['us']}],'es',''),[]);
  assert.deepEqual(selectOffers([{...global,store:'MuleRun'}],'es',''),[]);
});
test('shows page one before the remaining pages finish; preserves good results when a later page fails',async()=>{
  const {loadMarket}=await import('../website/assets/catalog.mjs');
  const response=(page,products,hasMore)=>({ok:true,json:async()=>({success:true,data:{country:'us',currency:'USD',page,products,hasMore}})});
  const requested=[];let first;let release;
  const slow=new Promise(r=>release=r);
  const load=loadMarket('us',new AbortController().signal,products=>first=products,async u=>{
    const p=+u.searchParams.get('page');requested.push(p);
    if(p===1)return response(1,['first'],true);
    if(p===2) {await slow;return response(2,['second'],true);}
    if(p===3)return {ok:false};
    if(p===4)return response(4,['fourth'],false);
    return response(5,[],false);
  });
  await new Promise(setImmediate);
  assert.deepEqual(first,['first']);
  assert.deepEqual(requested,[1,2,3,4,5]);
  release();
  assert.deepEqual(await load,{products:['first','second','fourth'],partial:true});
});
test('does not request more pages for small catalogs and rejects a mismatched response page',async()=>{
  const {loadMarket}=await import('../website/assets/catalog.mjs');
  let n=0;
  const request=async()=>{n++;return {ok:true,json:async()=>({success:true,data:{country:'es',currency:'EUR',page:1,products:[es],hasMore:false}})};};
  assert.deepEqual(await loadMarket('es',new AbortController().signal,()=>{},request),{products:[es],partial:false});
  assert.equal(n,1);
  await assert.rejects(loadMarket('us',new AbortController().signal,()=>{},request),/bad catalog/);
});
test('catalog preview is market-isolated, time-bounded, and does not expose a price',async()=>{
  const {readSnapshot}=await import('../website/assets/catalog.mjs');
  const now=Date.parse('2026-12-11T13:00:00Z');
  const snapshot={schema:1,market:'es',currency:'EUR',capturedAt:new Date(now-1).toISOString(),
    listings:[{name:'OPPO Reno 13 Pro',store:'OPPO',link:'https://example.com/reno',newPrice:100}]};
  assert.deepEqual(readSnapshot(snapshot,'es','reno pró',now)?.rows,[{name:es.name,store:es.store,link:es.affiliateUrl}]);
  assert.equal(readSnapshot(snapshot,'us','',now),null);
  assert.equal(readSnapshot(snapshot,'es','',now+6*60*60*1000),null);
  assert.equal(readSnapshot({...snapshot,capturedAt:new Date(now+1).toISOString()},'es','',now),null);
  assert.equal(readSnapshot({...snapshot,currency:'USD'},'es','',now),null);
  assert.deepEqual(readSnapshot(snapshot,'es','cafetera',now)?.rows,[]);
});
test('store and category filters can be combined; sort does not mutate the source',async()=>{
  const {catalogKind,filterCatalog}=await import('../website/assets/catalog.mjs');
  assert.equal(catalogKind('phones'),'electronics');
  assert.equal(catalogKind('Kitchen Appliances'),'home');
  assert.equal(catalogKind('other'),'other');
  const data=[{name:'Z',store:'A',category:'home'},{name:'A',store:'A',category:'home'},{name:'B',store:'B',category:'sports'},{name:'C',store:'A'}];
  assert.deepEqual(filterCatalog(data,'home','A','name','es').map(x=>x.name),['A','Z']);
  assert.deepEqual(filterCatalog(data,'other','A','','es').map(x=>x.name),['C']);
  assert.equal(data[0].name,'Z');
});
test('only recognized snapshot categories are carried through',async()=>{
  const {readSnapshot}=await import('../website/assets/catalog.mjs');
  const stamp=Date.parse('2026-12-11T13:00:00Z');
  const base={schema:1,market:'es',currency:'EUR',capturedAt:new Date(stamp).toISOString()};
  const row={name:es.name,store:es.store,link:es.affiliateUrl};
  assert.deepEqual(readSnapshot({...base,listings:[{...row,category:'home'},{...row,category:'constructor'}]},'es','',stamp)?.rows,[{...row,category:'home'},row]);
});
