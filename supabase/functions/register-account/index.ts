import { createClient } from "npm:@supabase/supabase-js@2.95.3";
const origin="https://joaocarvalho0102.github.io";
const headers={"Access-Control-Allow-Origin":origin,"Access-Control-Allow-Headers":"apikey, authorization, content-type, x-client-info","Access-Control-Allow-Methods":"POST, OPTIONS","Cache-Control":"no-store","Vary":"Origin","Content-Type":"application/json"};
const json=(x:unknown,status=200)=>new Response(JSON.stringify(x),{status,headers});
Deno.serve(async(req)=>{
 if(req.method==="OPTIONS")return new Response(null,{status:204,headers});
 if(req.method!=="POST")return json({error:"Método inválido"},405);
 if(req.headers.get("origin")!==origin)return json({error:"Origem inválida"},403);
 try{
  if(Number(req.headers.get("content-length")||0)>4096)return json({error:"Solicitação inválida"},400);
  const raw=await req.text();if(raw.length>4096)return json({error:"Solicitação inválida"},400);
  const input=JSON.parse(raw);
  const email=typeof input.email==="string"?input.email.trim().toLowerCase():"";
  const name=typeof input.name==="string"?input.name.trim():"";
  const password=typeof input.password==="string"?input.password:"";
  if(email.length>254||!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email)||!name||name.length>200||password.length<8||new TextEncoder().encode(password).length>72)return json({error:"Confira o e-mail, nome e senha (mínimo 8 caracteres, até 72 bytes)."},400);
  const url=Deno.env.get("SUPABASE_URL"),service=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if(!url||!service)return json({error:"Serviço indisponível"},503);
  const server=createClient(url,service,{auth:{persistSession:false,autoRefreshToken:false}});
  // Only new, pending requester accounts. Existing passwords and roles are never modified.
  // The database trigger enforces the server marker, quota and reserved administrator account.
  const {data,error}=await server.auth.admin.createUser({email,password,email_confirm:true,user_metadata:{full_name:name},app_metadata:{ata_signup:"pilot-v060"}});
  if(error||!data.user)return json({error:"Não foi possível criar a conta. Confira os dados; se já estiver cadastrado, use Entrar. Novos cadastros podem estar temporariamente limitados."},409);
  return json({created:true});
 }catch{return json({error:"Não foi possível concluir o cadastro."},400)}
});