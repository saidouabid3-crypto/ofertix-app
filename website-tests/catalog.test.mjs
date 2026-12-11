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
