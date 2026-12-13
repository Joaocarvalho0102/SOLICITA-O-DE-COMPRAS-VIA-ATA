import { createClient } from "npm:@supabase/supabase-js@2.95.3";
const origin="https://joaocarvalho0102.github.io";
const cors={"Access-Control-Allow-Origin":origin,"Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type","Access-Control-Allow-Methods":"POST, OPTIONS","Cache-Control":"no-store","Vary":"Origin"};
const json=(value:unknown,status=200)=>new Response(JSON.stringify(value),{status,headers:{...cors,"Content-Type":"application/json"}});
Deno.serve(async(req)=>{
 if(req.method==="OPTIONS")return new Response("ok",{headers:cors});
 if(req.method!=="POST")return json({error:"Método inválido"},405);
 try{
 const auth=req.headers.get("Authorization");
 if(!auth?.startsWith("Bearer "))return json({error:"Autenticação necessária"},401);
 const url=Deno.env.get("SUPABASE_URL"),anon=Deno.env.get("SUPABASE_ANON_KEY"),service=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
 if(!url||!anon||!service)return json({error:"Serviço não configurado"},503);
 const client=createClient(url,anon,{global:{headers:{Authorization:auth}},auth:{persistSession:false,autoRefreshToken:false}});
 const {data:{user},error:authError}=await client.auth.getUser();
 if(authError||!user)return json({error:"Sessão inválida"},401);
 const {data:admin,error:accessError}=await client.rpc("is_admin");
 if(accessError||admin!==true)return json({error:"Acesso administrativo necessário"},403);
 const input=await req.json();
 const email=typeof input.email==="string"?input.email.trim().toLowerCase():"";
 if(!email||email.length>254||!/^[^@\s]+@senaimt\.ind\.br$/.test(email)||input.identity_checked!==true)return json({error:"Confirme a identidade do funcionário e o e-mail cadastrado."},400);
 const {data:entry,error:entryError}=await client.from("employee_access").select("email,enabled").eq("email",email).maybeSingle();
 if(entryError||!entry?.enabled)return json({error:"Pré-cadastro não autorizado ou bloqueado"},403);
 const {data:existing,error:profileError}=await client.from("profiles").select("id").eq("email",email).maybeSingle();
 if(profileError)return json({error:"Não foi possível verificar o cadastro"},500);
 if(existing)return json({error:"Conta já existente. Nenhuma senha foi modificada."},409);
 // Geração criptográfica; credencial mostrada uma vez somente ao administrador autorizado.
 const alphabet="ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789";
 const random=crypto.getRandomValues(new Uint8Array(20));
 const password="A9!"+Array.from(random,b=>alphabet[b%alphabet.length]).join("");
 const server=createClient(url,service,{auth:{persistSession:false,autoRefreshToken:false}});
 const {data:created,error:createError}=await server.auth.admin.createUser({email,password,email_confirm:true});
 if(createError||!created.user)return json({error:"Não foi possível criar a conta. Verifique se ela já existe ou consulte a administração do Supabase."},409);
 return json({created:true,temporary_password:password});
 }catch{return json({error:"Falha ao provisionar a conta"},500)}
});
