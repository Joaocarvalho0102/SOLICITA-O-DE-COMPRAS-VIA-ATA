import { createClient } from "npm:@supabase/supabase-js@2.95.3";
const cors={"Access-Control-Allow-Origin":"https://joaocarvalho0102.github.io","Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type","Access-Control-Allow-Methods":"POST, OPTIONS","Cache-Control":"no-store"};
const reply=(body:unknown,status=200)=>new Response(JSON.stringify(body),{status,headers:{...cors,"Content-Type":"application/json"}});
Deno.serve(async(req)=>{
 if(req.method==="OPTIONS")return new Response(null,{status:204,headers:cors});
 if(req.method!=="POST")return reply({error:"Método inválido"},405);
 try{
 const auth=req.headers.get("Authorization");
 if(!auth)return reply({error:"Sessão necessária"},401);
 const url=Deno.env.get("SUPABASE_URL")!,anon=Deno.env.get("SUPABASE_ANON_KEY")!,service=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
 const db=createClient(url,anon,{global:{headers:{Authorization:auth}},auth:{persistSession:false,autoRefreshToken:false}});
 const {data:{user},error:ue}=await db.auth.getUser();
 if(ue||!user)return reply({error:"Sessão inválida"},401);
 const {data:admin,error:ae}=await db.rpc("is_admin");
 if(ae||admin!==true)return reply({error:"Acesso administrativo necessário"},403);
 const {order_id,action}=await req.json();
 if(action==="check-config"){
 const missing=["RESEND_API_KEY","RECEIPT_FROM"].filter(name=>!Deno.env.get(name)?.trim());
 return reply({configured:missing.length===0,missing});
 }
 if(typeof order_id!=="string"||!/^[0-9a-f-]{36}$/i.test(order_id))return reply({error:"Protocolo inválido"},400);
 const {data:o,error:oe}=await db.from("orders").select("id,number,email,status").eq("id",order_id).single();
 if(oe||!o||!["approved","rejected"].includes(o.status))return reply({error:"Decisão ainda não registrada"},409);
 const server=createClient(url,service,{auth:{persistSession:false,autoRefreshToken:false}});
 const {data:n,error:ne}=await server.from("order_decision_notifications").select("*").eq("order_id",order_id).single();
 if(ne||!n||n.decision!==o.status)return reply({error:"Notificação não encontrada"},404);
 if(n.sent_at)return reply({sent:true,already_sent:true});
 const mark=async(error:string,sent=false)=>{const r=await server.from("order_decision_notifications").update({last_attempt_at:new Date().toISOString(),last_error:error,...(sent?{sent_at:new Date().toISOString()}: {})}).eq("order_id",order_id).is("sent_at",null);return !r.error};
 const key=Deno.env.get("RESEND_API_KEY"),from=Deno.env.get("RECEIPT_FROM");
 if(!key||!from){await mark("Serviço de e-mail não configurado");return reply({error:"Serviço de e-mail não configurado; decisão registrada e envio pendente"},503)}
 const state=o.status==="approved"?"aprovada":"recusada";
 const body="Sua solicitação de compras foi "+state+". Ficamos à disposição para futuras dúvidas!\n\nSuporte Gerência de Competições Educacionais";
 const result=await fetch("https://api.resend.com/emails",{method:"POST",headers:{Authorization:"Bearer "+key,"Content-Type":"application/json","Idempotency-Key":"decision/"+o.id+"/"+o.status},body:JSON.stringify({from,to:[o.email],subject:"Solicitação "+o.number+" — "+state,text:body})});
 if(!result.ok){await mark("Falha no provedor de e-mail");return reply({error:"Decisão registrada; falha no envio de e-mail"},502)}
 if(!await mark("",true))return reply({error:"E-mail aceito pelo provedor, mas falhou o registro de envio. Não reenvie sem verificar."},500);
 return reply({sent:true});
 }catch{return reply({error:"Não foi possível enviar a decisão"},500)}
});