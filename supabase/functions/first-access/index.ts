import { createClient } from "npm:@supabase/supabase-js@2.95.3";
const origin="https://joaocarvalho0102.github.io";
const headers={"Access-Control-Allow-Origin":origin,"Access-Control-Allow-Headers":"apikey, authorization, content-type, x-client-info","Access-Control-Allow-Methods":"POST, OPTIONS","Cache-Control":"no-store","Vary":"Origin","Content-Type":"application/json"};
const json=(x:unknown,status=200)=>new Response(JSON.stringify(x),{status,headers});
Deno.serve(async(req)=>{
 if(req.method==="OPTIONS")return new Response(null,{status:204,headers});
 if(req.method!=="POST")return json({error:"Método inválido"},405);
 if(req.headers.get("origin")!==origin)return json({error:"Origem inválida"},403);
 try{
  const raw=await req.text();
  if(raw.length>4096)return json({error:"Solicitação inválida"},400);
  const input=JSON.parse(raw);
  const email=typeof input.email==="string"?input.email.trim().toLowerCase():"";
  const code=typeof input.code==="string"?input.code.trim().toLowerCase():"";
  const password=typeof input.password==="string"?input.password:"";
  if(email.length>254||!/^[^@\s]+@senaimt\.ind\.br$/.test(email)||!/^[0-9a-f]{48}$/.test(code)||password.length<8||password.length>72||new TextEncoder().encode(password).length>72)return json({error:"Confira o e-mail, o código e a senha (8 a 72 caracteres, até 72 bytes)."},400);
  const url=Deno.env.get("SUPABASE_URL"),service=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if(!url||!service)return json({error:"Serviço indisponível"},503);
  const server=createClient(url,service,{auth:{persistSession:false,autoRefreshToken:false}});
  const {data:activationId,error:consumeError}=await server.rpc("consume_employee_activation",{p_email:email,p_code:code});
  if(consumeError)return json({error:"Não foi possível validar o convite. Procure o administrador."},503);
  if(!activationId)return json({error:"Convite inválido, expirado, já utilizado ou conta já existente. Solicite orientação ao administrador."},403);
  const {data,error}=await server.auth.admin.createUser({email,password,email_confirm:true,app_metadata:{ata_activation_id:activationId}});
  if(error||!data.user)return json({error:"Não foi possível concluir a criação. Solicite um novo código ao administrador; se a conta já existir, use Entrar."},409);
  return json({created:true});
 }catch{return json({error:"Não foi possível concluir o primeiro acesso."},400)}
});