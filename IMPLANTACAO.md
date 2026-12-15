# Compras Via ATA FRC — piloto v0.6.0
Base visual: v0.5.0. Banco Supabase existente, sem SSO institucional. Autenticação própria por e-mail e senha (hash gerenciado pelo Supabase Auth; senhas nunca expostas ao administrador).
- Cadastro público de teste: Edge Function register-account, apenas novos solicitantes, pendentes, sem verificação de caixa postal. Limite inicial de 30 registros/24h; não usar dados reais antes de homologação.
- Administrador existente preservado. Verificar identidade e titularidade do e-mail por procedimento autorizado antes de liberar compras e definir equipe. Nenhum usuário pode promover a si mesmo ou criar outro administrador.
- Perfil: nome, telefone, foto JPEG/PNG redimensionada, e-mail de login somente leitura. RLS protege acesso. Alteração de senha exige login com a senha atual.
- Não foi alterada a senha da conta existente. Recuperação por e-mail depende do SMTP/serviço de envio. Não contornar restrições institucionais.
- Banco hospedado no Supabase, não instalado no computador. GitHub Pages continua publicando apenas código e catálogo ilustrativo, sem preços privados.
- V0.5.0 preservada no histórico; migrações aplicadas mantidas para auditabilidade; fluxos de convite anteriores aposentados.
- Antes da produção: validar login, cadastro, permissões, compras, limites, proteção contra abuso, rede institucional e tratamento de dados; configurar envio de comprovantes.
