const API = 'https://ofertix-api.onrender.com/products';
export const currencies = Object.freeze({es:'EUR', us:'USD'});
const copy = {
 es:['Cargando el catálogo…','No se pudo cargar el catálogo. Vuelve a pulsar Buscar.','No hay coincidencias en este mercado. Prueba otra marca o producto.','Ver en la tienda','Precio y stock: confirma en la tienda','Ver más','resultados','El stock y el precio final se confirman en la tienda.'],
 en:['Loading the catalog…','The catalog could not be loaded. Select Search to try again.','No matches in this market. Try another brand or product.','View at retailer','Check price and stock at retailer','Show more','results','Confirm stock and final price at the retailer.'],
 fr:['Chargement du catalogue…','Le catalogue est indisponible. Relancez la recherche.','Aucun résultat sur ce marché. Essayez une autre marque ou un autre produit.','Voir chez le marchand','Vérifiez le prix et le stock chez le marchand','Afficher plus','résultats','Vérifiez le stock et le prix final chez le marchand.'],
 ar:['جارٍ تحميل الكتالوغ…','تعذّر تحميل الكتالوغ. اضغط على بحث للمحاولة مرة أخرى.','لا توجد نتائج في هذا السوق. جرّب منتجاً أو علامة أخرى.','عرض في المتجر','تأكّد من السعر والتوفّر لدى المتجر','عرض المزيد','نتيجة','تأكّد من التوفّر والسعر النهائي لدى المتجر.']
};
export function cleanLink(s) {
  try {
    const u = new URL(s);
    if(u.protocol === 'https:' && !u.username && !u.password && !u.port &&
       /^(?:[a-z][a-z0-9-]*\.)+[a-z]{2,}$/i.test(u.hostname) &&
       !/\.(?:localhost|local|internal|onion|test)$/i.test(u.hostname)) return u.href;
  } catch {}
  return null;
}
export function normalize(s) {
  return String(s ?? '').normalize('NFD').replace(/\p{M}/gu,'').toLowerCase().replace(/[^\p{L}\p{N}]+/gu,' ').trim();
}
export function selectOffers(products, market, query) {
  const c = currencies[market];
  if (!c || !Array.isArray(products)) return [];
  const terms = normalize(query).split(' ').filter(Boolean);
  const seen = new Set();
  return products.flatMap(p => {
    if (!p || (p.countryCode !== market && !(p.countryCode === 'global' &&
         p.isExplicitlyGlobal === true && Array.isArray(p.shipsTo) && p.shipsTo.includes(market))) ||
        p.currency !== c || p.normalizedCurrency !== c ||
        !Array.isArray(p.availableCountries) || !p.availableCountries.includes(market) ||
        p.publicVisible !== true || p.visibleToUsers !== true || p.admissionStatus !== 'approved' ||
        p.status !== 'active' || p.isExpired !== false || p.pickupOnly === true ||
        p.pricePeriod || p.priceType || /^(revel|mulerun|martinic audio)$/i.test(p.store) ||
        !p.name || !p.store || typeof p.name !== 'string' || typeof p.store !== 'string') return [];
    const key = normalize(p.name + ' ' + p.store);
    if (!terms.every(s => normalize(p.name + ' ' + (p.brand || '') + ' ' + p.store).split(' ').some(word => word.startsWith(s))) ||
        seen.has(key)) return [];
    const link = cleanLink(p.affiliateUrl);
    if (!link) return [];
    seen.add(key);
    // App/catalog estimates, including last-import timestamps, are not verified retail prices.
    return [{name:p.name,store:p.store,link}];
  });
}
async function loadPage(market, page, signal, request) {
  const req = new URL(API);
  req.search = new URLSearchParams({country:market,page:String(page),limit:'40'});
  const response = await request(req,{signal,credentials:'omit',referrerPolicy:'no-referrer'});
  if (!response.ok) throw new Error('catalog unavailable');
  const json=await response.json(); const p=json?.data;
  if (json?.success !== true || p?.country !== market || p?.currency !== currencies[market] ||
      p?.page !== page || !Array.isArray(p?.products)) throw new Error('bad catalog');
  return p;
}
export async function loadMarket(market, signal, onFirstPage=()=>{}, request=fetch) {
  const first=await loadPage(market,1,signal,request);
  onFirstPage(first.products);
  if(first.hasMore !== true || first.products.length === 0) return {products:first.products,partial:false};
  const rest=await Promise.allSettled([2,3,4,5].map(page=>loadPage(market,page,signal,request)));
  const products=[...first.products];
  let partial=false;
  for(const entry of rest) {
    if(entry.status==='rejected') {partial=true;continue;}
    const {value}=entry;
    products.push(...value.products);
    if(value.hasMore !== true || value.products.length===0) break;
  }
  return {products,partial};
}
const partialCopy={
  es:'Algunos resultados no se pudieron cargar. Vuelve a buscar para completar el catálogo.',
  en:'Some results could not load. Search again to complete the catalog.',
  fr:'Certains résultats sont indisponibles. Relancez la recherche pour compléter le catalogue.',
  ar:'تعذّر تحميل بعض النتائج. أعد البحث لتحميل باقي الكتالوغ.'
};
function mount() {
  const form=document.querySelector('[data-catalog-form]');
  if (!form) return;
  const section=document.querySelector('#catalog-results'), status=document.querySelector('[data-catalog-status]');
  const list=document.querySelector('[data-catalog-results]'), more=document.querySelector('[data-catalog-more]');
  const market=form.elements.market, input=form.elements.q;
  const language=document.documentElement.lang;
  const t=copy[language]||copy.es, partialText=partialCopy[language]||partialCopy.es;
  const params = new URLSearchParams(location.search);
  if (Object.hasOwn(currencies,params.get('market'))) market.value=params.get('market');
  input.value=(params.get('q')||'').slice(0,100);
  let pending, sequence=0, shown=0, rows=[];
  const caches=new Map();
  more.textContent=t[5];
  const el=(tag,txt,className)=>{const n=document.createElement(tag);n.textContent=txt;if(className)n.className=className;return n;};
  function render(limit=12) {
    if (!Number.isInteger(limit)) limit=12;
    const next=rows.slice(shown,shown+limit);
    for(const row of next) {
      const card=el('li','','catalog-card');
      const name=el('h3',row.name); name.dir='auto';
      const store=el('p',row.store); store.dir='auto';
      const link=el('a',t[3]);link.href=row.link;link.target='_blank';link.rel='sponsored nofollow noopener noreferrer';link.setAttribute('aria-label',t[3]+' · '+row.name);
      card.append(store,name,el('p',t[4]),link);list.append(card);
    }
    shown+=next.length;more.hidden=shown>=rows.length;
  }
  async function search(scroll) {
    const id=++sequence, selected=market.value, q=input.value.trim();
    pending?.abort();
    pending=new AbortController();
    const current=pending;
    const timeout=setTimeout(()=>current.abort(),18000);
    section.hidden=false;section.setAttribute('aria-busy','true');status.textContent=t[0];more.hidden=true;
    list.replaceChildren();shown=0;rows=[];
    if(scroll) section.scrollIntoView({block:'start'});
    try {
      let entry=caches.get(selected);
      if(!entry || Date.now()-entry.time>120000) {
        const result=await loadMarket(selected,current.signal,products=>{
          if(id!==sequence) return;
          rows=selectOffers(products,selected,q);
          render();
          if (rows.length) {
            section.setAttribute('aria-busy','false');
            status.textContent=rows.length+' '+t[6]+' · '+currencies[selected]+'. '+t[0];
          }
        });
        entry={...result,time:Date.now()};
        if(!entry.partial && id===sequence) caches.set(selected,entry);
      }
      if(id!==sequence) return;
      rows=selectOffers(entry.products,selected,q);
      const fullText=rows.length+' '+t[6]+' · '+currencies[selected]+'. '+t[7];
      status.textContent=rows.length ? (entry.partial ? fullText+' '+partialText : fullText) : (entry.partial ? partialText : t[2]);
      render(Math.max(0,12-shown));
    } catch { if(id===sequence) status.textContent=t[1]; }
    finally { clearTimeout(timeout);if(id===sequence)section.setAttribute('aria-busy','false'); }
  }
  form.addEventListener('submit',e=>{e.preventDefault();search(true);});
  market.addEventListener('change',()=>search(false));
  more.addEventListener('click',render);
  form.hidden=false;
  search(false);
}
if (typeof document !== 'undefined') mount();
