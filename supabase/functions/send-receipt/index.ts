import { createClient } from "npm:@supabase/supabase-js@2.95.3";
import { PDFDocument, StandardFonts, rgb } from "npm:pdf-lib@1.17.1";
const cors={"Access-Control-Allow-Origin":"https://joaocarvalho0102.github.io","Cache-Control":"no-store","Access-Control-Expose-Headers":"Content-Disposition","Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type","Access-Control-Allow-Methods":"POST, OPTIONS"};
const response=(body:unknown,status=200)=>new Response(JSON.stringify(body),{status,headers:{...cors,"Content-Type":"application/json"}});
const money=(v:number)=>v.toLocaleString("pt-BR",{style:"currency",currency:"BRL"}).replace(/\u00a0/g," ");
const clean=(v:unknown)=>String(v??"").replace(/[\u0000-\u001f]/g," ").replace(/[“”]/g,'"').replace(/[‘’]/g,"'").replace(/[^\u0020-\u00ff]/g,"?");
Deno.serve(async(req)=>{
if(req.method==="OPTIONS")return new Response("ok",{headers:cors});if(req.method!=="POST")return response({error:"Método inválido"},405);
try{
const auth=req.headers.get("Authorization");if(!auth)return response({error:"Autenticação necessária"},401);
const db=createClient(Deno.env.get("SUPABASE_URL")!,Deno.env.get("SUPABASE_ANON_KEY")!,{global:{headers:{Authorization:auth}}});
const {data:{user},error:authError}=await db.auth.getUser();if(authError||!user)return response({error:"Sessão inválida"},401);
const {order_id,action='email'}=await req.json();if(!['pdf','email'].includes(action))return response({error:'Ação inválida'},400);if(typeof order_id!=="string"||!/^[0-9a-f-]{36}$/i.test(order_id))return response({error:"Protocolo inválido"},400);
const {data:o,error}=await db.from("orders").select("*,order_items(*)").eq("id",order_id).single();if(error||!o)return response({error:"Solicitação não encontrada"},404);
const key=Deno.env.get("RESEND_API_KEY"),from=Deno.env.get("RECEIPT_FROM");if(action==="email"&&(!key||!from))return response({error:"Serviço de e-mail não configurado"},503);
const {data:team}=await db.from("team_settings").select("logo").eq("team",o.team).order("year",{ascending:false}).limit(1).maybeSingle();
const pdf=await PDFDocument.create(),font=await pdf.embedFont(StandardFonts.Helvetica),bold=await pdf.embedFont(StandardFonts.HelveticaBold),blue=rgb(.08,.26,.62),gray=rgb(.36,.39,.43);
let page=pdf.addPage([595.28,841.89]),y=790;
const text=(s:unknown,x:number,yy:number,size=10,b=false,color=rgb(.12,.13,.15))=>page.drawText(clean(s),{x,y:yy,size,font:b?bold:font,color});
const right=(s:unknown,x:number,yy:number,size=10,b=false)=>text(s,x-(b?bold:font).widthOfTextAtSize(clean(s),size),yy,size,b);
const rule=(yy:number,color=blue)=>page.drawLine({start:{x:44,y:yy},end:{x:551,y:yy},thickness:1.2,color});
const wrap=(s:unknown,width:number,size=9)=>{const words=clean(s).split(/\s+/),out:string[]=[];let line="";for(const w of words){if(font.widthOfTextAtSize(line+" "+w,size)>width&&line){out.push(line);line=w}else line+=(line?" ":"")+w;while(font.widthOfTextAtSize(line,size)>width&&line.length>1){let k=line.length-1;while(k>1&&font.widthOfTextAtSize(line.slice(0,k),size)>width)k--;out.push(line.slice(0,k));line=line.slice(k)}}if(line)out.push(line);return out};
if(team?.logo&&/^data:image\/(png|jpeg);base64,/.test(team.logo)){try{const [head,b64]=team.logo.split(","),bytes=Uint8Array.from(atob(b64),c=>c.charCodeAt(0)),img=head.includes("png")?await pdf.embedPng(bytes):await pdf.embedJpg(bytes),dim=img.scaleToFit(65,52);page.drawImage(img,{x:44,y:740,width:dim.width,height:dim.height})}catch{/* logo inválida: segue sem imagem */}}
text("COMPRAS VIA ATA FRC",team?.logo?119:44,790,15,true,blue);text(o.team,team?.logo?119:44,770,11,true);right("SOLICITAÇÃO DE COMPRA",551,790,13,true);right(o.number+(o.revision?" • Rev. "+o.revision:""),551,771,11,true);right(new Date(o.created_at).toLocaleDateString("pt-BR"),551,753,10);rule(728);text("DOCUMENTO NÃO FISCAL",44,710,9,true,gray);text("SOLICITANTE",44,684,9,true,gray);text(o.requester,44,667,12,true);text(o.email,44,651,10);y=628;
const oc=[...new Set(o.order_items.map((i:any)=>i.oc).filter(Boolean))].join(" / ")||"Não informada";for(const line of wrap("OC de referência da ATA: "+oc,500,10)){text(line,44,y,10);y-=14}y-=14;
const header=()=>{text("CÓDIGO / DESCRIÇÃO / VARIANTE",44,y,9,true,gray);right("QTD.",389,y,9,true);right("UNIT.",466,y,9,true);right("TOTAL",551,y,9,true);rule(y-7,gray);y-=22};header();
const next=()=>{page=pdf.addPage([595.28,841.89]);text("COMPRAS VIA ATA FRC",44,800,13,true,blue);right(o.number,551,800,10,true);y=770;header()};
let total=0;for(const i of o.order_items){const lines=wrap(i.sku+" - "+i.name+(i.color||i.spec?" | "+[i.color,i.spec].filter(Boolean).join(" / "):""),305);const val=Number(i.price)*Number(i.quantity);total+=val;if(y<90)next();right(i.quantity+" "+i.unit,389,y,9);right(money(Number(i.price)),466,y,9);right(money(val),551,y,9,true);for(const line of lines){if(y<70)next();text(line,44,y,9);y-=12}rule(y-3,rgb(.86,.87,.89));y-=15}
if(y<145)next();rule(y);text("TOTAL ESTIMADO",44,y-24,12,true);right(money(total),551,y-24,16,true);text("VALIDAÇÃO GERENCIAL",44,y-65,9,true,gray);text("Nome / assinatura: _____________________________ Data: ____/____/______",44,y-84,10);text("Não representa nota fiscal nem compra efetivada.",44,y-105,9,false,gray);
const bytes=await pdf.save();const filename=(o.number+" - "+o.team).replace(/[<>:"/\\|?*\u0000-\u001f]/g,"_").trim().slice(0,180)+".pdf";if(action==="pdf")return new Response(bytes,{headers:{...cors,"Content-Type":"application/pdf","Content-Disposition":"attachment; filename*=UTF-8\x27\x27"+encodeURIComponent(filename)}});let binary="";for(const byte of bytes)binary+=String.fromCharCode(byte);
const email=await fetch("https://api.resend.com/emails",{method:"POST",headers:{Authorization:"Bearer "+key,"Content-Type":"application/json","Idempotency-Key":"receipt/"+o.id+"/revision/"+(o.revision||0)},body:JSON.stringify({from,to:[o.email],subject:"Solicitação de compra | "+o.number,text:"Segue em anexo o comprovante de sua solicitação para validação do gerente imediato. Documento não fiscal.",attachments:[{filename:filename,content:btoa(binary)}]})});
if(!email.ok)return response({error:"Falha no provedor de e-mail"},502);return response({sent:true});
}catch{return response({error:"Não foi possível gerar ou enviar o comprovante"},500)}
});
