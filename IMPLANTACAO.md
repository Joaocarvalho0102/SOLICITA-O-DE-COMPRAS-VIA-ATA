# Compras Via ATA FRC — piloto v0.6.6
Base visual preservada: v0.5.0. Novo projeto Supabase, sem SSO institucional.
- Instalação limpa: supabase/install-v061.sql e supabase/migrations/20261215_reserved_owner_pending_bootstrap.sql. Não reaplicar migrações antigas de convite.
- Cadastro de solicitantes pelo portal, senha protegida pelo Supabase Auth; conta pendente até liberação. O e-mail reservado para o administrador inicial é cadastrado privadamente no banco, nunca no código.
- Para ativar o administrador inicial: o proprietário do projeto deve desativar o cadastro público direto (Allow new users to sign up), criar a conta em Authentication > Users > Add user > Create new user, escolher senha própria e confirmar administrativamente a identidade. A conta criada fica pendente; o proprietário do projeto precisa liberar explicitamente o UUID verificado no banco. Não há promoção automática por e-mail, nem senha padrão no código.
- Perfil: nome, telefone, foto e e-mail de login. Senhas e chaves privilegiadas jamais são publicadas. Alteração de senha exige autenticação.
- Catálogo restaurado privadamente a partir da cópia de referência (111 itens). Validar preços e atas antes de compras reais.
- Banco hospedado no Supabase, não no computador. O projeto anterior não estava acessível no momento da nova implantação; não foram migrados usuários, pedidos ou senhas antigos.
- Antes da produção: validar login, cadastro, aprovação, compras, controle de abuso, firewall, proteção de dados e envio de comprovantes (SMTP/Resend não configurados).

## V0.6.2
Carrinho flutuante, foto/equipe no cabeçalho, PDF nomeado por OC e equipe, envio manual do comprovante. Decisões registradas com notificação pendente auditável e reenvio administrativo. Para envio real, configurar RESEND_API_KEY e RECEIPT_FROM (remetente autorizado) nos segredos Edge Functions. Sem configuração, PDF continua disponível e e-mail fica pendente. Não compartilhar chaves no GitHub. Nenhum envio retroativo de decisões anteriores.

## V0.6.3
Correção do gatilho de cadastro: aceita contas criadas no painel Authentication > Users e na função register-account, sempre pendentes e sem conceder privilégios por metadados. Continua exigindo confirmação da identidade e vinculação de equipe para liberar compras. A conta administrativa existente não foi alterada. Painel de administração permite verificar presença dos dois segredos de e-mail sem revelar valores. A entrega depende de conta Resend, chave válida e remetente autorizado. Não enviar chaves pelo chat ou publicar no GitHub.

## V0.6.4
Novas contas recebem acesso padrão automaticamente, sem aprovação manual, após autenticação e confirmação exigida pelo Supabase. Contas antes pendentes e confirmadas foram liberadas, exceto bloqueios administrativos auditados. A conta administrativa existente e a separação de permissões foram preservadas. Catálogo ativo e pedidos próprios são liberados a solicitantes; administração, alterações de produtos e decisões de pedidos continuam restritas. Equipe inicial A definir até atribuição administrativa. Em piloto, a função register-account confirma contas sem comprovar posse do e-mail; antes de produção, restringir público e verificar identidade. Envio de e-mail continua dependente da configuração do provedor.

## V0.6.5
A validação gerencial aparece no início da administração. O administrador pode revisar quantidades e remover itens de pedidos pendentes, com transação, controle de revisão e auditoria antes/depois. Não é permitido esvaziar a solicitação; use Recusar. A decisão e o PDF utilizam os dados revisados. Usuários padrão não editam solicitações após envio. Removido botão Instalar, mantido fallback offline. Carrinhos exibem somente ícone e preço.

## V0.6.6 — envio de comprovante
Após registrar uma nova OC, o portal tenta enviar o PDF ao endereço associado à solicitação usando a Edge Function send-receipt. Abrir comprovantes antigos não dispara envios automáticos; o botão Enviar para o e-mail continua disponível. Falhas de envio não cancelam a OC nem impedem baixar o PDF. O destinatário é obtido do banco, não de campo livre do navegador. Para entrega real, configure RESEND_API_KEY e RECEIPT_FROM nos segredos do projeto, com remetente de domínio autorizado; o painel Serviço de e-mail verifica a presença dos segredos. Para recuperação de senha, opcionalmente configure o SMTP do mesmo provedor nas configurações Auth, sem reutilizar endpoints de recuperação para enviar documentos. Não armazenar credenciais no GitHub. Não foi configurada conta externa nem efetuado envio real nesta atualização.
