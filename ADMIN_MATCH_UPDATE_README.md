# FCPL 2026 Admin Match Update

This complete website package keeps the approved green theme and single index.html navigation. The old random-draw auction control cards are hidden in Admin (their DOM remains for compatibility with existing scripts). The Match Management form is the primary visible admin workflow.

Sign in to Supabase with a user present in `public.fcpl_match_admins`. If the match form remains unavailable, verify authorization rather than exposing it publicly.

Choose a database fixture, enter result type, scores, wickets, balls, winner and optional Player of the Match. Save Draft does not affect public standings; Confirm Result does.

Fixture times remain TBC. No data or database schema is changed by uploading this package. Back up your website before replacing it.

Static JavaScript syntax and HTML checks completed. Live Supabase testing not performed.
