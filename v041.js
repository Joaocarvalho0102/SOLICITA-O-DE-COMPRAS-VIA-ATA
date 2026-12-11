/* v0.4.2 — fotos por SKU, etiquetas não destrutivas e preservação de seleções. */
window.ATA_IMAGE_UPDATES = {"000000000147366":{"previous":"https://images.nexusapp.co/assets/c5/0e/bb/100251345.jpg","current":"https://joaocarvalho0102.github.io/SOLICITA-O-DE-COMPRAS-VIA-ATA/assets/filamentos.webp"},"000000000151228":{"previous":"https://sovol.uk/cdn/shop/articles/PLA_vs_PETG_vs_ABS_Which_Filament_Should_You_Choose.png?v=1776312967&width=700","current":"https://joaocarvalho0102.github.io/SOLICITA-O-DE-COMPRAS-VIA-ATA/assets/filamentos.webp"},"000000000143262":{"previous":"https://sovol.uk/cdn/shop/articles/PLA_vs_PETG_vs_ABS_Which_Filament_Should_You_Choose.png?v=1776312967&width=700","current":"https://joaocarvalho0102.github.io/SOLICITA-O-DE-COMPRAS-VIA-ATA/assets/filamentos.webp"},"000000000147736":{"previous":"https://acdn-us.mitiendanube.com/stores/002/688/138/products/tpu_branco-290f432284dd80ed5d17376555099027-1024-1024.webp","current":"https://joaocarvalho0102.github.io/SOLICITA-O-DE-COMPRAS-VIA-ATA/assets/filamentos.webp"},"000000000146935":{"previous":"https://www.tudoemacrilico.com/media/catalog/product/cache/ebd33fa67d0860d79e515ee268e8835d/s/c/screenshot_2024-05-21_at_18.30.13_4.png","current":"https://joaocarvalho0102.github.io/SOLICITA-O-DE-COMPRAS-VIA-ATA/assets/chapas-acrilico-policarbonato.webp"},"000000000147565":{"previous":"https://www.tudoemacrilico.com/media/catalog/product/cache/ebd33fa67d0860d79e515ee268e8835d/s/c/screenshot_2024-05-21_at_18.30.13_4.png","current":"https://joaocarvalho0102.github.io/SOLICITA-O-DE-COMPRAS-VIA-ATA/assets/chapas-acrilico-policarbonato.webp"},"000000000146933":{"previous":"https://www.tudoemacrilico.com/media/catalog/product/cache/ebd33fa67d0860d79e515ee268e8835d/s/c/screenshot_2024-05-21_at_18.30.13_4.png","current":"https://joaocarvalho0102.github.io/SOLICITA-O-DE-COMPRAS-VIA-ATA/assets/chapas-acrilico-policarbonato.webp"},"000000000148685":{"previous":"https://www.laserbloom.co.za/cdn/shop/collections/Sheets_4fb042a8-0473-448e-8c6c-822f26d52f10_2048x.jpg?v=1770319214","current":"https://joaocarvalho0102.github.io/SOLICITA-O-DE-COMPRAS-VIA-ATA/assets/chapas-acrilico-policarbonato.webp"},"000000000150398":{"previous":"https://www.laserbloom.co.za/cdn/shop/collections/Sheets_4fb042a8-0473-448e-8c6c-822f26d52f10_2048x.jpg?v=1770319214","current":"https://joaocarvalho0102.github.io/SOLICITA-O-DE-COMPRAS-VIA-ATA/assets/chapas-acrilico-policarbonato.webp"},"000000000150019":{"previous":"https://www.laserbloom.co.za/cdn/shop/collections/Sheets_4fb042a8-0473-448e-8c6c-822f26d52f10_2048x.jpg?v=1770319214","current":"https://joaocarvalho0102.github.io/SOLICITA-O-DE-COMPRAS-VIA-ATA/assets/chapas-acrilico-policarbonato.webp"},"000000000148688":{"previous":"https://www.laserbloom.co.za/cdn/shop/collections/Sheets_4fb042a8-0473-448e-8c6c-822f26d52f10_2048x.jpg?v=1770319214","current":"https://joaocarvalho0102.github.io/SOLICITA-O-DE-COMPRAS-VIA-ATA/assets/chapas-acrilico-policarbonato.webp"},"000000000127177":{"previous":"https://cdn.manomano.com/pim-media/images/medium/a60e3839adf0eab8e49beee7ac432d74b28f8a01.jpg","current":"https://joaocarvalho0102.github.io/SOLICITA-O-DE-COMPRAS-VIA-ATA/assets/machos-helicoidais.webp"},"000000000127182":{"previous":"https://cdn.manomano.com/pim-media/images/medium/a60e3839adf0eab8e49beee7ac432d74b28f8a01.jpg","current":"https://joaocarvalho0102.github.io/SOLICITA-O-DE-COMPRAS-VIA-ATA/assets/machos-helicoidais.webp"},"000000000127181":{"previous":"https://cdn.manomano.com/pim-media/images/medium/a60e3839adf0eab8e49beee7ac432d74b28f8a01.jpg","current":"https://joaocarvalho0102.github.io/SOLICITA-O-DE-COMPRAS-VIA-ATA/assets/machos-helicoidais.webp"},"000000000094711":{"previous":"https://cdn.manomano.com/pim-media/images/medium/a60e3839adf0eab8e49beee7ac432d74b28f8a01.jpg","current":"https://joaocarvalho0102.github.io/SOLICITA-O-DE-COMPRAS-VIA-ATA/assets/machos-helicoidais.webp"}};
(()=>{
function productVisual(p){
 const s=String(p.description||p.name||'').toUpperCase().normalize('NFD').replace(/[\u0300-\u036f]/g,'').replace(/(\d),\s+(\d)/g,'$1,$2');
 const name=String(p.name||'').toUpperCase().normalize('NFD').replace(/[\u0300-\u036f]/g,'');
 const out={photo:'',measure:'',material:'',detail:''};
 if(/^PARAFUSO\b/.test(name)){
  const m=s.match(/\bM\s*(\d+(?:[.,]\d+)?)\s*[X×]\s*(\d+(?:[.,]\d+)?)/i);
  const d=s.match(/\b(\d+(?:[.,]\d+)?)\s*[X×]\s*(\d+(?:[.,]\d+)?)\s*MM\b/i);
  if(m)out.measure='M'+m[1]+' × '+m[2]+' mm';
  else if(d)out.measure='Ø '+d[1]+' × '+d[2]+' mm';
  out.material=/\bINOX\b/.test(s)?'AÇO INOX':/ACO LIGA/.test(s)?'AÇO LIGA'+(/CLASSE\s*12[,.]9/.test(s)?' · 12.9':''):/ROSCA SOBERBA/.test(s)?'ROSCA SOBERBA':'PARAFUSO';
  out.detail=/ABAULADA/.test(s)?'Cabeça abaulada':/CILINDRIC/.test(s)?'Cabeça cilíndrica':/PHILIPS/.test(s)?'Phillips':'';
 }else if(/^CHAPA\b/.test(name)){
  const m=s.match(/ESPESSURA\s*:\s*(\d+(?:[.,]\d+)?)\s*MM\b/)||s.match(/\b(\d+(?:[.,]\d+)?)\s*MM\b(?=\s*[,;.])/);
  const d=s.match(/(?:DIMENSOES|MEDIDAS|MEDINDO)\s*:\s*(\d+(?:[.,]\d+)?)\s*(MM|CM|M)?\s*[X×]\s*(\d+(?:[.,]\d+)?)\s*(MM|CM|M)\b/);
  if(m)out.measure=m[1]+' mm';
  if(d)out.detail=d[1]+(d[2]?' '+d[2].toLowerCase():'')+' × '+d[3]+' '+d[4].toLowerCase();
  if(/POLICARBONATO/.test(name)){out.photo='assets/chapas-acrilico-policarbonato.webp';out.material='POLICARBONATO'+(/FUME/.test(s)?' FUMÊ':'')}
  else if(/ACRILICO/.test(name)){out.photo='assets/chapas-acrilico-policarbonato.webp';out.material='ACRÍLICO'+(/TRANSPARENTE/.test(s)?' TRANSP.':'')}
  else if(/MDF/.test(name))out.material='MDF CRU';
  else if(/ALUMINIO/.test(name))out.material='ALUMÍNIO';
  if(out.material.startsWith('ACRÍLICO')&&d&&d[1]==='1,03'&&d[3]==='2,03'&&d[4]==='CM')out.detail+=' · validar medida';
 }else if(/^MACHO\b/.test(name)){
  out.photo='assets/machos-helicoidais.webp';out.material='MACHO HELICOIDAL';
  const m=s.match(/\bM\s*(\d+)(?:\s*[X×]\s*(\d+(?:[.,]\d+)?))?/);
  const pitch=s.match(/PASSO ROSCA\s*:\s*(\d+(?:[.,]\d+)?)\s*MM/);
  if(m)out.measure='M'+m[1]+(pitch?' × '+pitch[1]:m[2]?' × '+m[2]:'');
 }else if(/^FILAMENTO\b/.test(name)){
  out.photo='assets/filamentos.webp';
  const m=s.match(/\bFILAMENTO\s+(PETG|PLA(?: HIGH IMPACT)?|ABS|TPU)\b/);
  out.material=m?m[1]:'FILAMENTO';const diameter=s.match(/DIAMETRO\s*:\s*(\d+(?:[.,]\d+)?)\s*MM/),weight=s.match(/\b(\d+(?:[.,]\d+)?)\s*KG\b/);out.measure=[diameter?diameter[1]+' mm':'',weight?weight[1]+' kg':''].filter(Boolean).join(' · ');const color=s.match(/COR\s*:\s*([A-Z]+)\b/);if(color)out.detail='Cor: '+color[1].toLowerCase();
 }
 return out;
}
const originalRender=render;
const drafts=new Map();let owner=undefined;
const idOf=card=>String(card.dataset.productId||card.querySelector('[data-vadd]')?.dataset.vadd||'');
function effectiveImage(p){const change=window.ATA_IMAGE_UPDATES[p.sku];if(change&&(!p.image||p.image===change.previous||p.image===change.current))return change.current;return p.image||''}
function localAsset(src){const base="https://joaocarvalho0102.github.io/SOLICITA-O-DE-COMPRAS-VIA-ATA/assets/";return src.startsWith(base)?'assets/'+src.slice(base.length)+'?v=0.4.2':src}
render=()=>{
 const currentOwner=db?user?.id||'guest':'demo';
 if(owner!==currentOwner){drafts.clear();owner=currentOwner}
 else for(const card of $('products').querySelectorAll('.card')){const id=idOf(card);if(!id)continue;drafts.set(id,{qty:card.querySelector('.vqty')?.value,color:card.querySelector('.vcolor')?.value,spec:card.querySelector('.vspec')?.value})}
 originalRender();
 const byId=new Map(products.map(p=>[String(p.id),p]));
 for(const card of $('products').querySelectorAll('.card')){
  const id=idOf(card),p=byId.get(id);if(!p)continue;
  const draft=drafts.get(id);
  if(draft){for(const [cls,key] of [['.vqty','qty'],['.vcolor','color'],['.vspec','spec']]){const input=card.querySelector(cls),value=draft[key];if(input&&value!=null&&(input.tagName!=='SELECT'||[...input.options].some(o=>o.value===value)))input.value=value}}
  const v=productVisual(p),src=effectiveImage(p);const old=card.querySelector('img,.placeholder');if(!old||(!v.measure&&!v.material&&!window.ATA_IMAGE_UPDATES[p.sku]))continue;
  const previousFallback=old.tagName==='IMG'&&old.nextElementSibling?.classList.contains('placeholder')?old.nextElementSibling:null;
  const caption=card.querySelector('small.muted');const replacement=window.ATA_IMAGE_UPDATES[p.sku];if(caption&&/imagem/i.test(caption.textContent))caption.textContent=replacement&&src===replacement.current?'Imagem ilustrativa fornecida':'Imagem ilustrativa';
  const fig=document.createElement('div');fig.className='product-media-v041';old.before(fig);
  const fallback=document.createElement('div');fallback.className='placeholder';fallback.textContent='⚙';fallback.hidden=!!src;
  if(/^https:\/\//i.test(src)){const img=document.createElement('img');img.loading='lazy';img.alt='Imagem ilustrativa de '+p.name;img.onerror=()=>{img.hidden=true;fallback.hidden=false};fig.append(img,fallback);img.src=localAsset(src)}
  else{fallback.hidden=false;fig.append(fallback)}
  old.remove();previousFallback?.remove();
  if(v.measure||v.material){const badge=document.createElement('div');badge.className='product-spec-sticker';for(const [tag,cls,value] of [['span','sticker-material',v.material],['strong','',v.measure],['span','sticker-detail',v.detail]]){if(value){const e=document.createElement(tag);if(cls)e.className=cls;e.textContent=value;badge.append(e)}}fig.append(badge);fig.classList.add('has-sticker')}
 }
};
$('category').onchange=()=>render();render();
})();
