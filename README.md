# Meu Foco

App Flutter (Android/iOS) com backend Supabase (Postgres + Auth + API REST automática).

## 1. Configurar o Supabase
1. Crie um projeto em https://supabase.com.
2. Em **SQL Editor**, cole e rode `supabase/migrations/0001_schema.sql` (tabelas, RLS, gatilho de novo usuário, view de progresso).
3. Em **Authentication → Providers**, deixe **Email** ligado (para testar, pode desligar "Confirm email").
4. Em **Project Settings → API**, copie a **Project URL** e a **anon key**.

## 2. Rodar o app
```powershell
cd app
flutter pub get
flutter run --dart-define=SUPABASE_URL=https://SEU.supabase.co --dart-define=SUPABASE_ANON_KEY=SUA_ANON_KEY
```
As chaves não ficam no repositório. Cada usuário só vê os próprios dados (Row Level Security).

## Limitações atuais
- **Tempo de uso das redes**: só no Android, via UsageStatsManager. O usuário precisa liberar "Acesso ao uso" (o app abre a tela). No iOS isso exige o Screen Time API (FamilyControls), que ainda não foi feito.
- **Bloqueio real de apps**: ainda não. A lista de apps bloqueados e a pausa consciente existem no app, mas interceptar a abertura do Instagram etc. exige um AccessibilityService no Android (e FamilyControls no iOS).
- O modo noturno guarda o horário; o bloqueio automático depende do item acima.
