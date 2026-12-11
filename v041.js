/* v0.4.3 — fotos por SKU, etiquetas não destrutivas e preservação de seleções. */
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
 }else if(/^ARRUELA\b/.test(name)){
  const m=s.match(/\bM\s*(\d+)\b/),di=s.match(/DIAMETRO INTERNO\s*:\s*(\d+(?:[.,]\d+)?)\s*MM/),de=s.match(/DIAMETRO EXTERNO\s*:\s*(\d+(?:[.,]\d+)?)\s*MM/),e=s.match(/ESPESSURA\s*:\s*(\d+(?:[.,]\d+)?)\s*MM/);
  out.material='ARRUELA LISA'+(/ZINCADO/.test(s)?' · ZINCADA':'');out.measure=m?'M'+m[1]:'';
  out.detail=[di?'Ø int. '+di[1]+' mm':'',de?'Ø ext. '+de[1]+' mm':'',e?'Esp. '+e[1]+' mm':''].filter(Boolean).join(' · ');
 }else if(/^PORCA\b/.test(name)){
  const m=s.match(/\bM\s*(\d+)\b/),d=s.match(/DIAMETRO\s*:\s*(\d+(?:[.,]\d+)?)/),passo=s.match(/PASSO ROSCA\s*:?\s*(\d+(?:[.,]\d+)?)/),chave=s.match(/CHAVE\s*:?\s*(\d+(?:[.,]\d+)?)/),corpo=s.match(/COMPRIMENTO DO CORPO\s*:\s*(\d+(?:[.,]\d+)?)/);
  out.material=/REBITE/.test(s)?'PORCA REBITE':'PORCA AUTOTRAVANTE';out.measure=m?'M'+m[1]:d?'M'+d[1]:'';
  if(passo)out.measure+=' × '+passo[1].replace('.',',');
  out.detail=[chave?'Chave '+chave[1].replace('.',',')+' mm':'',corpo?'Corpo '+corpo[1]+' (descrição)':'',/ZINCADO/.test(s)?'Zincada':/BICROMATIZADO/.test(s)?'Bicromatizada':''].filter(Boolean).join(' · ');
 }else if(/^CABO\b/.test(name)){
  const awg=s.match(/\b(\d+)\s*AWG\b/),volts=s.match(/TENSAO MAXIMA\s*:\s*(\d+)\s*V/);
  out.material=/BATERIA/.test(name)?'CABO DE BATERIA':'CABO DE SILICONE';out.measure=awg?awg[1]+' AWG':'';
  out.detail=[/SB50/.test(s)?'SB50':'',volts?volts[1]+' V máx.':'',/COBRE ESTANHO/.test(s)?'Cobre estanhado':''].filter(Boolean).join(' · ');
 }else if(/^KIT DE CABOS JUMPER\b/.test(name)){
  const cm=s.match(/COMPRIMENTO DE\s*(\d+)\s*CM/),fios=s.match(/(\d+)\s*FIOS/);
  out.material='JUMPER DUPONT';out.measure=cm?cm[1]+' cm':'';
  out.detail=[fios?fios[1]+' fios':'',/MACHO-FEMEA/.test(s)?'Macho–fêmea':''].filter(Boolean).join(' · ');
 }else if(/^ESTEIRA PORTA CABOS\b/.test(name)){
  const m=s.match(/(\d+)\s*X\s*(\d+)\s*MM\s*X\s*(\d+)\s*M\b/);
  out.material='ESTEIRA PORTA CABOS';out.measure=m?m[1]+' × '+m[2]+' mm':'';out.detail=m?'Comprimento '+m[3]+' m':'';
 }else if(/^DISCO\b/.test(name)){
  const grit=s.match(/\bGR\s*(\d+)/),diam=s.match(/DIAMETRO\s*:?\s*(\d+(?:[.,]\d+)?)\s*"/),hole=s.match(/FURO\s*(?:DE\s*)?(\d+(?:[.,]\d+)?)\s*MM/);
  out.material=/FLAP/.test(s)?'DISCO FLAP':'DISCO DE CORTE';
  if(grit){out.measure='GR '+grit[1];out.detail=[diam?'Ø '+diam[1]+'"':'',hole?'Furo '+hole[1]+' mm':''].filter(Boolean).join(' · ')}
  else{const cut=s.match(/(\d+\s+\d+\/\d+)\s*['"]/),furo=s.match(/FURO\s*(\d+\/\d+)/);out.measure=cut?cut[1]+'"':'';out.detail=furo?'Furo '+furo[1]+'"':''}
 }else if(/^MALHA\b/.test(name)){
  const m=s.match(/(\d+(?:[.,]\d+)?)\s*MM\b/);out.material='MALHA NÁUTICA EXPANSIVA';out.measure=m?'Ø '+Number(m[1])+' mm':'';
 }else if(/^ESPAGUETE\b/.test(name)){
  const m=s.match(/DIAMETRO\s*:\s*(\d+(?:[.,]\d+)?)\s*MM/),volts=s.match(/ATE\s*(\d+)\s*V/);out.material='TERMO-RETRÁTIL';out.measure=m?'Ø '+m[1]+' mm':'';out.detail=volts?'Até '+volts[1]+' V':'';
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
function localAsset(src){const base="https://joaocarvalho0102.github.io/SOLICITA-O-DE-COMPRAS-VIA-ATA/assets/";return src.startsWith(base)?'assets/'+src.slice(base.length)+'?v=0.4.3':src}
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
