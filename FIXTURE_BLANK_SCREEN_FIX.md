# FCPL Match Centre blank screen correction

The screenshot showed the Points Table working with zero results while the Fixtures and Results tabs appeared blank. The previous code relied on populated `fcpl_matches` rows for fixture cards.

The corrected website now:
- Always displays the 15 agreed *proposed* league fixtures if the database has no fixtures yet.
- Displays an explicit "No confirmed match results yet" message instead of an empty Results tab.
- Shows a useful error if Match Centre database queries fail.
- Keeps the approved FCPL theme and all other pages unchanged.
- Does not insert or alter any Supabase records.

To enable actual result entry, configure the database and run `FCPL_FIXTURE_SEED.sql` after verifying team names.
