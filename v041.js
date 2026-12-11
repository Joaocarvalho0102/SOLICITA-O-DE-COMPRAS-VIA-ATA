/* v0.4.1 — fotos locais e etiquetas técnicas de leitura rápida. */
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
  out.material=m?m[1]:'FILAMENTO';out.measure='1,75 mm · 1 kg';if(/COR\s*:\s*BRANCO/.test(s))out.detail='Cor: branco';
 }
 return out;
}
const originalRender=render;
render=()=>{
 originalRender();
 const byId=new Map(products.map(p=>[String(p.id),p]));
 for(const card of $('products').querySelectorAll('.card')){
  const p=byId.get(String(card.dataset.productId||card.querySelector('[data-vadd]')?.dataset.vadd||''));if(!p)continue;
  const v=productVisual(p);if(!v.photo&&!v.measure&&!v.material)continue;
  const old=card.querySelector('img,.placeholder');if(!old)continue;
  const caption=card.querySelector('small.muted');if(caption&&/imagem/i.test(caption.textContent))caption.textContent=v.photo?'Imagem ilustrativa fornecida':'Imagem ilustrativa';
  const fig=document.createElement('div');fig.className='product-media-v041';
  old.before(fig);
  if(v.photo){const img=document.createElement('img');img.loading='lazy';img.alt='Imagem ilustrativa de '+v.material;img.src=v.photo+'?v=0.4.1';img.onerror=()=>{img.hidden=true;fallback.hidden=false};const fallback=document.createElement('div');fallback.className='placeholder';fallback.textContent='⚙';fallback.hidden=true;fig.append(img,fallback);old.remove();const sibling=fig.nextElementSibling;if(sibling?.classList.contains('placeholder'))sibling.remove()}
  else{fig.append(old);const fallback=fig.nextElementSibling;if(fallback?.classList.contains('placeholder'))fig.append(fallback)}
  if(v.measure||v.material){const badge=document.createElement('div');badge.className='product-spec-sticker';if(v.material){const material=document.createElement('span');material.className='sticker-material';material.textContent=v.material;badge.append(material)}if(v.measure){const measure=document.createElement('strong');measure.textContent=v.measure;badge.append(measure)}if(v.detail){const detail=document.createElement('span');detail.className='sticker-detail';detail.textContent=v.detail;badge.append(detail)}fig.append(badge);fig.classList.add('has-sticker')}
 }
};
$('category').onchange=()=>render();render();
})();
