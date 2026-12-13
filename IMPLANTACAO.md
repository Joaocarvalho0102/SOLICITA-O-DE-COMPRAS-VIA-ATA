# Implantação V0.5.3 — Compras Via ATA FRC

O GitHub Pages hospeda a interface. Não é ambiente autorizado para armazenamento de dados institucionais. Enquanto config.js estiver vazio, o site é demonstrativo e não cria contas de funcionários.

## Banco e autenticação
1. Criar projeto Supabase na conta/organização autorizada.
2. Em projeto vazio, executar somente `supabase/install.sql` no SQL Editor. O arquivo reúne o esquema e a migração de usuários em uma transação e verifica a estrutura e permissões básicas. Não executar os arquivos separados depois dele. Se já houver banco com versão anterior, conferir as migrações aplicadas; aplicar a anual OC se ainda necessária e então employee_access. Fazer backup antes.
3. Em Authentication, manter e-mail/senha ativo e desativar cadastro público (Allow new users to sign up). Não desativar a confirmação global: o administrador provisiona contas após verificar a identidade e a função admin.createUser as confirma sem envio de e-mail. O e-mail é identificador do portal, sem SSO institucional. Manter proteção contra abuso e alterações de e-mail sob controle. O proprietário deve fazer a configuração no painel; o conector não altera as configurações de Auth.
4. No SQL Editor privado, cadastrar o domínio institucional real e o primeiro administrador, substituindo TODOS os valores de exemplo. Não publicar nomes ou e-mails de funcionários no repositório.

```sql
insert into public.allowed_domains(domain) values ('exemplo.invalid');
insert into public.employee_access(email,full_name,team,role,enabled)
values ('admin@exemplo.invalid','Nome do administrador','Administração','admin',true);
```

5. O primeiro administrador é criado de forma administrativa no Supabase após conferência de identidade. Para contas existentes, usar a senha já cadastrada. Em Administração > Usuários e permissões, pré-autorizar funcionários e definir função, equipe e status; clicar em Criar conta para gerar uma senha provisória, entregá-la em canal seguro e solicitar que o funcionário use Alterar senha após entrar. O endpoint não redefine senhas de contas existentes. Publicar provision-employee com JWT obrigatório; a função verifica sessão e permissões no servidor. Alterações de permissão são auditadas.
6. Preencher config.js com Project URL e Publishable Key (ou anon key). Nunca colocar service_role, senha do banco ou SMTP no GitHub. Importar o catálogo privado de 111 itens com valores revisados em Administração.
7. Publicar a Edge Function send-receipt e configurar RESEND_API_KEY e RECEIPT_FROM nos segredos do projeto; verificar domínio remetente, entregabilidade e limites do plano. O envio real não é validado até testar recebimento.

## Aceite antes de liberar
- [ ] Primeiro administrador entra com credenciais próprias do portal.
- [ ] E-mail não autorizado e conta bloqueada não acessam dados privados.
- [ ] Solicitante não consegue cadastrar usuários, consultar pedidos alheios ou alterar preço diretamente pela API.
- [ ] Administrador cadastra, altera equipe, promove e bloqueia; não pode remover seu próprio acesso.
- [ ] Catálogo privado tem 111 produtos, preços conferidos e imagens corretas.
- [ ] Pedido com variantes gera OC sequencial, documento não fiscal e e-mail com PDF recebido.
- [ ] Consolidação, dashboard e exportação conferem com os pedidos.
- [ ] Teste de troca anual, criação administrativa sem e-mail, alteração de senha autenticada e acesso móvel.
- [ ] Aprovação institucional da hospedagem, privacidade, retenção e tratamento de dados; revisão de segurança e teste em ambiente de homologação.

Não importar dados fictícios para produção. O estado de demonstração permanece local e separado. A interface por si só não comprova segurança; as regras do banco e os testes acima são essenciais.
