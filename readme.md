# Spendora

Spendora is a responsive, cloud-synced daily expense tracker built with plain HTML,
CSS, and JavaScript. It uses Supabase for authentication, expense storage, profiles,
events, and profile photos. A Vercel serverless function provides the Spendora AI
assistant with Gemini.

## Features

- Email/username registration, login, password reset, and password recovery
- Add, edit, delete, move, and export expenses
- Casual Expenses and shared event tabs
- Today, 7-day, 30-day, monthly, and custom-date totals
- CSV export
- User profile with name, location, time zone, social links, and uploaded photo
- Light/dark theme
- Spendora AI chat for questions about saved expenses
- Privacy Policy and Contact Us dialogs
- Responsive footer with LinkedIn, Instagram, X, and GitHub links
- Animated Spendora footer watermark with cursor-following color

## Project Structure

```text
.
├── index.html          # Complete frontend application
├── api/chat.js         # Vercel serverless endpoint for Spendora AI
├── supabase-events.sql # Supabase tables, policies, storage, and event setup
├── vercel.json         # Static deployment configuration
└── readme.md           # Project documentation
```

## Requirements

- A Supabase project
- A Vercel account for the serverless AI endpoint
- A Gemini API key for Spendora AI
- A modern browser with JavaScript enabled

## Supabase Setup

1. Create a Supabase project.
2. Open the Supabase SQL Editor.
3. Create the base `public.expenses` table using the SQL below.
4. Run `supabase-events.sql`.

The SQL file creates or updates the profile, shared event, event budget, profile
photo storage, RLS policies, and event-related database objects. The base
`public.expenses` table must exist before the SQL file is run.

Create the base expenses table:

```sql
create table if not exists public.expenses (
  id uuid primary key default gen_random_uuid(),
  expense_id text unique,
  user_id uuid not null references auth.users(id) on delete cascade,
  expense_name text not null,
  amount numeric(12,2) not null check (amount > 0),
  expense_date date not null,
  created_at timestamptz not null default now()
);

alter table public.expenses enable row level security;

create policy "Users can view their own expenses"
on public.expenses for select to authenticated
using (auth.uid() = user_id);

create policy "Users can create their own expenses"
on public.expenses for insert to authenticated
with check (auth.uid() = user_id);

create policy "Users can update their own expenses"
on public.expenses for update to authenticated
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

create policy "Users can delete their own expenses"
on public.expenses for delete to authenticated
using (auth.uid() = user_id);
```

The frontend supports both `id` and `expense_id` identifiers so existing expense
tables can continue to work.

## Frontend Configuration

The frontend Supabase values are defined near the beginning of `index.html`:

```javascript
const SUPABASE_URL = "https://your-project.supabase.co";
const SUPABASE_ANON_KEY = "your-publishable-key";
```

Replace these values with your own Supabase project URL and anon/publishable key.
If they are left as placeholder values, the app can use credentials saved in
browser local storage from the setup screen.

Do not place a Supabase service-role key in the frontend.

## Local Development

The application is a static site. Serve it from the project directory:

```bash
python3 -m http.server 8000
```

Open `http://localhost:8000`.

The Spendora AI endpoint is only available through a Vercel-compatible runtime
or a local environment that provides the `/api/chat` route.

## Vercel and Spendora AI Setup

Deploy the project to Vercel and configure these environment variables:

```text
SUPABASE_URL=https://your-project.supabase.co
SUPABASE_ANON_KEY=your-publishable-key
GEMINI_API_KEY=your-gemini-api-key
```

The `/api/chat` endpoint:

- Requires an authenticated Supabase session
- Loads up to 500 recent expense records for the current user
- Sends only those records and the user's question to Gemini
- Returns a grounded answer without inventing expense records

## Usage

1. Register or log in.
2. Add expenses using the expense form.
3. Use the event tabs to organize expenses into named events.
4. Choose a date period to view its total and expense rows.
5. Export the current saved expense list as CSV.
6. Click the header profile photo to edit profile, language, or security settings.
7. Open Spendora AI from the compact launcher to ask about saved expenses.

## Footer and Contact

The footer includes:

- Privacy Policy dialog
- Contact Us dialog
- LinkedIn, Instagram, X, and GitHub links
- Dynamic copyright year
- Animated Spendora watermark

The Contact Us form prepares a prefilled GitHub issue. The footer social URLs are
example links and should be replaced with the project's official profiles.

## Security Notes

- Use only the Supabase anon/publishable key in `index.html`.
- Keep the service-role key and Gemini key on the server.
- The SQL policies restrict profile and expense access to the authenticated owner.
- Shared events are visible to authenticated users, while event creation,
  rename, and deletion are restricted to the event creator.

## Browser Support

The app uses modern browser APIs including:

- Supabase JS
- Dialog elements
- CSS custom properties
- `color-mix()` and CSS gradients
- Pointer events

Older browsers may not display every visual effect.