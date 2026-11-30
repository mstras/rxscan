# Changelog

## 1.3.0
- New **Prescriptions** page: everything in your sheet, most recently added first, split up by year.
  - Year tabs with counts, a section per year with its total, and tiles for what you paid, what insurance paid and what you saved.
  - Pick a single year to see a "You paid by month" chart.
  - Search across medication, pharmacy, prescriber, patient and Rx number; filter by pharmacy, prescriber and patient; sort by date added, date filled, medication or amount paid (or click a column header). Your filters are remembered.
  - Rows added in the last 7 days are marked New, and each row links to its receipt photo.
  - After adding prescriptions, the confirmation links straight to the page.
- The page reads your own sheet with your Google sign-in (no new permissions). Results are cached for a minute; Refresh rereads the sheet.
- README: a full Google setup walkthrough with a screenshot, a table of what to enter on each Google page, and troubleshooting.
- The "Set up Google sign-in" reminder no longer pops up while you're already on the Google setup page.

## 1.2.0
**Google setup is mostly automatic.**
- **Copy setup command → Open Cloud Shell → paste.** A script creates the Google Cloud project, turns on the Sheets, Drive and Picker APIs, creates an API key restricted to the Picker API and your RxScan address, and sends the API key and project number back to RxScan with a one-time code. If Cloud Shell can't reach RxScan, it prints a setup code to paste instead. Safe to run again.
- **A new Google setup page with six numbered steps.** It shows live status, links that open each Google Cloud page directly on your project, and copy buttons for every value (app name, authorized domain, scope, origin, redirect URI).
- **Checks against Google:** whether the API key exists, whether the client ID and secret work, and whether the client belongs to the same project as the API key.
- The consent screen and sign-in client still need a few clicks in Google Cloud. Google shut down the only API for creating OAuth clients in March 2026, and it only ever made clients for Identity-Aware Proxy.


## 1.1.1
**Dependency updates.** No new features and no setting changes.
- The image now runs on Python 3.15 (was 3.12).
- Photo reading: Pillow 13 and pillow-heif 1.8 (iPhone HEIC photos).
- Newer minimum versions of httpx, requests and google-auth.
- CI: newer versions of the checkout and Docker build actions.

## 1.1.0
**Everyone gets their own sheet and folder.**
- Sign in with Google. Only emails on the People list can sign in.
- On first sign-in, RxScan creates the person's own sheet (bold headers, frozen top row) and a "RxScan Receipts" Drive folder. They can switch to existing ones with the Google file picker, create new ones, choose the tab, and turn per-year photo folders on or off.
- Uses Google's `drive.file` permission: RxScan only reaches files it created or that the person picked.
- Admin pages: **People** (add, make admin, remove, which also revokes Google access and signs them out), **Reading receipts**, and **Google setup** (a checklist with the exact addresses to paste, plus a credentials test).
- Members can't change admin settings. The last admin can't be removed or demoted.
- The admin password (admin / admin123 by default) stays as a fallback and keeps the 1.0 server-wide Apps Script connection.

**New design**
- Pharmacy-label review cards. Fields the model couldn't read clearly turn the label amber and name the field. Editing a flagged field clears its flag.
- Desktop layout with a sidebar, a pinned scan panel, drag-and-drop photos, and labels in columns.
- Bundled fonts (Public Sans, Barlow Condensed) so the installed app looks right offline. Dark mode.

**Fixes**
- The welcome notice no longer disappears on the very first visit (the service worker reloaded the page when it first took control).

**Upgrade notes:** everyone is signed out once, because the sign-in cookie format changed. New data (`rxscan.db`, `secret.key`) is created in `./data` automatically.

## 1.0.0
First release: photo → vision model → review → Google Sheet via an Apps Script bridge or service account; receipt copies to Drive or the server; installable PWA with an offline queue; sign-in page.
