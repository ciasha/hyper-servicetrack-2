# Hyper ServiceTrack

Hyper-branded responsive multi-brand service-call management starter for multimedia and household appliances. Built with React/Vite and Supabase. Designed for office staff, technicians and managers.

## Included
- Email/password sign-in through Supabase Auth.
- Role-aware views: office and managers can view all calls; technicians can view only calls assigned to them.
- Service-call capture with customer, South African mobile, brand, product, model, serial number, warranty and fault details.
- Assignment at call creation, status tracking, team list and basic reports.
- Supabase Row Level Security policies and an SMS Edge Function using Twilio credentials stored as server secrets.
- Responsive layout for phones, tablets and desktop browsers.

## Important status
This is a deployable starter project, not a live hosted service. You must create and configure your own Supabase and SMS-provider accounts, add staff users, deploy the app and test SMS delivery before using it with real customers. Demo data from the earlier in-chat mockup is not included in the cloud database.

## 1. Create the database and authentication
1. Create a project at https://supabase.com.
2. In Authentication settings, enable Email/password. For a private staff app, disable public sign-ups after creating the first administrator.
3. Open SQL Editor and run `supabase/schema.sql`.
4. In Authentication > Users, create each staff login.
5. Insert a matching profile row for each auth user in SQL Editor, using that user's UUID:

```sql
insert into public.profiles (id, full_name, role)
values ('AUTH-USER-UUID', 'Manager Name', 'manager');
```

Roles are `manager`, `office`, or `technician`. Create at least one manager first. Add technicians as `technician`, office users as `office`. Do not give technicians manager access.

## 2. Run locally

```bash
npm install
cp .env.example .env
```

Set `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` in `.env` from Supabase Project Settings > API. Then:

```bash
npm run dev
```

For a production build: `npm run build`. Deploy the generated `dist/` directory to a static host such as Vercel or Netlify. Configure the same two Vite environment variables in the host's project settings and redeploy.

## 3. Configure SMS

The included Edge Function uses Twilio. Create a Twilio account and obtain an account SID, auth token and an SMS-capable sender number approved for your destination. South African delivery, sender-ID rules, registration, pricing and trial-account restrictions depend on the provider and current local requirements; verify these with Twilio before launch.

Install and link the Supabase CLI, then set secrets (never put these in frontend `.env`):

```bash
supabase secrets set TWILIO_ACCOUNT_SID=your_sid TWILIO_AUTH_TOKEN=your_token TWILIO_FROM_NUMBER=your_sender
supabase functions deploy send-sms
```

The app requests an SMS after call registration, assignment status, and completion status. The SMS function restricts sending to office and manager roles. Test with your own opted-in number first. Obtain customer consent and provide a way to opt out before sending operational SMS at scale.

## 4. Security and launch checklist
- Keep Supabase service-role keys and SMS credentials server-side only.
- Review the RLS policies in `supabase/schema.sql` with your administrator. Test each role with separate test accounts before loading customer data.
- Use strong passwords and enable MFA for managers where possible.
- Add audit logging, file storage for repair photos, parts/inventory, assignment editing, customer consent/opt-out, and richer reporting before relying on this for regulated or high-volume operations.
- Configure backups, privacy notice, retention policy and incident contacts.
- Verify that technicians cannot query another technician's records and that inactive staff accounts are disabled.

## Current scope limitations
This starter currently supports assignment when a call is created; reassignment UI, detailed repair-note entry, photo uploads, warranty claim workflows, CSV/PDF exports and a customer-facing portal are planned extensions. The included reports are basic status counts, not a full analytics suite.
