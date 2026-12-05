# Salik Upskill 2 (development branch)

A new student practice app under `v2/` on a separate branch. The existing root app is untouched. This is a **staging implementation**, not a replacement for the production site.

## Implemented

- Responsive student sign-in and registration through Supabase Auth.
- Navigation for Reading R1–R5, Listening L1–L5, Speaking S1–S5, Writing W1–W2.
- Set and question views with stable question IDs, recorded speaking responses on the device, basic timers, saved answers, and server-side objective scoring for Reading and Listening.
- Database isolation policies and server-only answer lookup.

## Run

1. Apply `db/001_core.sql` in a staging Supabase project and review security before student enrollment.
2. Put the extracted question bank in local `data/` (never commit `answer-key.private.json`). Set `SUPABASE_URL` and `SUPABASE_SERVICE_ROLE_KEY` in your shell and run `node scripts/import-bank.mjs` from this repository directory. Imported questions remain unpublished until reviewed.
3. Review content and rights, then explicitly publish approved items. Do not distribute answer keys.
4. Set `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` in Netlify environment variables; build command is `npm run build`, publish directory `web`. Use a **new staging site**. The build generates a browser config containing only a publishable key.
5. Run `npm run check` when the separate local `data/` export is present.

## In progress

The three modes currently share the set runner; a fully timed serial mock engine, teacher dashboards, AI feedback, durable audio, automatic speaking preparation, transcript handling, user invitations, and cost/load testing remain to be implemented. The current Reading and Listening score is exact-answer practice feedback. Speaking and Writing responses are saved without a score. There is no official Cambridge equivalence.

Do not deploy this branch over the existing site yet. A public repository contains source code only; the private answer key and service role key stay outside GitHub.
