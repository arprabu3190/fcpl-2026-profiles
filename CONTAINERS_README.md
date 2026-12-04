# FCPL 2026: single index.html, three separate views

Fixtures, Results and Points Table are separate top-level `<section class="view">` containers **inside index.html**. Existing FCPL navigation switches between them with the original `app.js` view function. No extra HTML pages or internal Match Centre tab buttons.

The authenticated Admin match-entry form is inside the existing Admin view.

Existing Home, Players, Showcase, Teams, Admin, approved green theme, typography, logo, stadium and Supabase auction logic are preserved.

No database changes required if Match Centre tables and fixtures are already installed.

Static HTML/JS checks passed; live Supabase/browser tests remain necessary.
