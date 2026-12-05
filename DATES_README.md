# FCPL fixture dates update

Confirmed: M01-M15 league Saturday 30 January 2027; M16-M18 knockouts Sunday 31 January 2027. Start times remain TBC.

The website remains a single index.html with three view containers. Knockout placeholders are displayed even if M16-M18 are not in Supabase. When real knockout records exist, those are displayed instead.

The optional `FCPL_CONFIRMED_DATES_UPDATE.sql` updates existing records only. It will not insert knockout rows because the current schema requires two real team IDs; playoff teams are unknown until league qualification. It does not alter start times. Run only after checking your database backup and that M01-M15 exist.

No changes to original approved theme, logos, players or auction code.
