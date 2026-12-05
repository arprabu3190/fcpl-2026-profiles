# FCPL 2026: numeric Player ID order

This is a complete GitHub replacement package based on the latest available approved green-theme website with Match Management.

- Player Showcase Previous/Next and selector use numeric Player ID order, never auction_order or draw_sequence.
- P009 sorts before P010; missing IDs are skipped.
- No random draw, shuffle or automatic public current-player jumps.
- Player status and team allocation remain in existing Supabase tables.
- Match Fixtures, Results and Points Table remain in index.html.
- Original emerald/lime/gold styling and Segoe UI/Georgia typography retained.
- No SQL or database reset is needed. Existing draw/sequence data remains untouched.

Static checks only: live Supabase and browser testing still required.
