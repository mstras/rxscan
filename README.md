# RxScan

[![Build & publish image](https://github.com/mstras/rxscan/actions/workflows/docker.yml/badge.svg)](https://github.com/mstras/rxscan/actions/workflows/docker.yml)

Photograph a pharmacy receipt or Rx bag label. A vision model reads each prescription into 22 columns, you check it on a pharmacy-label card, and it's added to **your own** Google Sheet, with the receipt photo saved to **your own** Drive folder and linked from the row.

Each person signs in with Google and gets their own sheet and folder. You choose who can sign in.

| Phone | Web |
|---|---|
| ![Phone screens](docs/mockups/overview.png) | ![Web screens](docs/mockups/overview-web.png) |

- **Per-person:** each person signs in with Google. On first sign-in RxScan creates their sheet ("RxScan – Name", headers in bold) and a "RxScan Receipts" folder, or they pick existing ones with the Google file picker.
- **Least access:** RxScan uses Google's `drive.file` permission, so it can only reach the sheet and folder it created or that the person picked. Nothing else in their Drive.
- **Admin controls:** People (who can sign in, who is admin), how receipts are read (model and key), and Google setup. Members only change their own sheet and folder.
- **Review that's quick to scan:** each prescription is shown as an Rx label. Fields the model couldn't read clearly turn the label amber and say which ones to check.
- **Installable app (PWA):** works offline, queues photos taken without signal, keeps drafts if the app is closed, and accepts photos from the Android share sheet. On a computer, drag photos onto the page.

## Quick start
```bash
mkdir -p ~/rxscan && cd ~/rxscan
curl -fsSLO https://raw.githubusercontent.com/mstras/rxscan/main/docker-compose.yml
docker compose up -d          # http://<server-ip>:8096
```
1. Sign in with the built-in admin password (**admin / admin123**; set `APP_USERNAME`/`APP_PASSWORD` in `.env` to change it).
2. **Reading receipts:** paste a Gemini API key (or Claude, or point at Ollama).
3. **Google setup:** follow the steps below (about 5 minutes, once).
4. **People:** add your own Gmail as admin, plus anyone else. Sign out and **Sign in with Google**.

`./data` holds the user database, encrypted Google tokens, settings and keys. Back it up. Its permissions are fixed automatically (`PUID`/`PGID` in the compose file).

## Google setup (one time, about 5 minutes)
Sign-in with Google needs a Google Cloud project that belongs to you. RxScan does most of the work, and its **Google setup** page (admin only) walks you through the rest, ticking off each step as it's done.

![The Google setup page](docs/screenshots/google-setup.png)

**Before you start:** open RxScan at its **https** address (for example `https://rxscan.example.com` behind your reverse proxy). Google only accepts https, and the setup page builds every address from the one you're on. If RxScan sees plain http, it says so at the top of the page. You can also set `PUBLIC_URL` in `.env`.

### Step 1: Project, APIs and API key (automated)
1. In RxScan → **Google setup**, press **Copy setup command**.
2. Press **Open Cloud Shell**. That's Google's terminal in the browser, already signed in to your Google account, with nothing to install.
3. Paste the command and press Enter. Press Enter again to create a new project, or type the ID of an existing one.

The script ([`app/setup/google-setup.sh`](app/setup/google-setup.sh), short and readable):
- creates a project named **RxScan**;
- turns on the **Google Sheets**, **Drive** and **Picker** APIs;
- creates an API key called `rxscan-picker` that only works for the Picker API, and only from your RxScan address;
- sends the API key and project number back to RxScan.

The setup page updates by itself within a few seconds. The command contains a one-time code: it works once and expires after an hour. Copy a fresh command to run it again. Rerunning is safe; it reuses the project and key it made before.

If RxScan isn't reachable from the internet, for example because it's behind a login page or on your home network only, the script prints a line starting with `rxscan-setup:`. Paste it into **Cloud Shell couldn't reach RxScan?** under step 1.

### Steps 2–5: four short Google Cloud forms
Google offers no way to automate these, so each step in RxScan has a link that opens the right page for your project, plus copy buttons for every value. Tick each step off when it's done.

| Step | Google Cloud page | What to enter |
|---|---|---|
| 2. Branding | Google Auth Platform → **Branding** (press **Get started** if asked) | App name `RxScan`, your email as support and developer contact, and your main domain under **Authorized domains** (e.g. `example.com` for `rxscan.example.com`) |
| 3. Audience | **Audience** | User type **External**, then **Publish app**. While it says *Testing*, Google signs everyone out every 7 days. RxScan only asks for a non-sensitive permission, so publishing needs no review. |
| 4. Data access | **Data access** → Add or remove scopes | Paste `https://www.googleapis.com/auth/drive.file` under "Manually add scopes", then **Update** and **Save** |
| 5. Sign-in client | **Clients** → Create client | Type **Web application**. Authorized JavaScript origin `https://rxscan.example.com`, authorized redirect URI `https://rxscan.example.com/auth/google/callback`. Then paste the **client ID** and **client secret** into RxScan and press **Save and test**. |

**Save and test** checks the client ID and secret with Google. It also warns if the client was created in a different project from the API key, which is an easy mistake when you have several projects.

### Step 6: Add people and sign in
Under **People**, add your own Gmail as an **admin**, plus anyone else who should use RxScan. Sign out, then choose **Sign in with Google**. Each person gets their own sheet and receipt folder on first sign-in.

### Doing it without the script
Prefer to click through yourself, or can't use Cloud Shell? Open **Do this step by hand instead** under step 1:
- create a project;
- enable the three APIs;
- create an API key restricted to the Picker API and your address;
- paste the project ID, project number and key.

You can also set everything in `.env`: `GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET`, `GOOGLE_API_KEY`, `GOOGLE_PROJECT_NUMBER` and `GOOGLE_PROJECT_ID`. Pre-approve admins with `ADMIN_EMAILS=you@gmail.com`.

### Troubleshooting
| What you see | What to do |
|---|---|
| Script: "Couldn't create a project" | You've reached your project limit. Rerun and type the ID of an existing project. |
| Script: "This setup command expired or was already used" (RxScan prints a setup code instead) | Paste the setup code into RxScan, or copy a fresh command. |
| Google: `redirect_uri_mismatch` when signing in | The redirect URI in the client doesn't exactly match what step 5 shows (https, no trailing slash). Edit the client and copy it again. |
| Everyone gets signed out after a week | The app is still in *Testing*. Open **Audience** and press **Publish app**. |
| "isn't on RxScan's list yet" | Add that email under **People**. |
| The file picker shows an error | The API key must allow your RxScan address. Rerun the setup command from that address, or edit the key's website restrictions. |
| A work (Google Workspace) account is refused | The Workspace admin may block third-party apps. Personal Gmail accounts work. |

## Upgrading
- **From 1.1:** pull the new image and restart. Existing Google setups keep working, and the setup page picks up where you are.

### From 1.0
- Pull the new image and restart. Everyone is signed out once, because the sign-in cookie format changed.
- The admin password keeps working and still uses your 1.0 Apps Script connection, sheet and Drive folder (now under **Google setup → Older connection**). People who sign in with Google use their own sheet and folder instead.
- New settings live in `data/`; nothing in your existing `.env` needs to change.

## Your prescriptions

**Prescriptions** (in the sidebar, or the list icon on a phone) shows everything in your sheet, most recently added first, split up by year. Search, filter by pharmacy, prescriber or patient, and sort by any column. Pick a year to see what you paid each month.

![Prescriptions page](docs/screenshots/prescriptions.png)

It reads your own sheet when you open it, so rows you edit or add in Google Sheets show up too (press Refresh if you just changed something). Columns are matched by their header names, so you can reorder them. Signing in with the admin password doesn't show this page, since that account has no sheet of its own.

## Install as an app
Open the https address. **iPhone:** Safari → Share → **Add to Home Screen**. **Android/desktop Chrome:** Settings → **Install**. The installed app keeps its own sign-in, so you sign in once more inside it.

## Columns
Date Filled, Patient, Medication, Strength, Form, Quantity, Days Supply, Refills Left, Rx Number, NDC, Prescriber, Pharmacy, Pharmacy Address, Pharmacy Phone, Insurance, Retail Price, Insurance Paid, Savings, You Paid, Payment Method, Transaction ID, Notes, Receipt (link to the photo), Source Image, Added At.

Edit `app/fields.py` to change them. If a sheet already has its own headers, values go under matching header names and a Receipt column is added if missing.

## Reading receipts
| Provider | Notes |
|---|---|
| Gemini (default) | `gemini-3.8-flash` recommended; `gemini-3.5-flash-lite` is cheaper. On the free tier Google may use requests to improve its products, so turn on billing for medical receipts. |
| Claude | `claude-sonnet-5-5`. Very accurate on crumpled thermal receipts. |
| Ollama | Fully local. Needs a vision model; slow and less accurate on a CPU-only server. |

Everyone shares the admin's key.

## Security
- Sign-in is required for everything except icons, scripts, the manifest and `/healthz`.
- Google sign-in only admits emails on the People list. Removing someone signs them out everywhere and revokes RxScan's Google access.
- Google refresh tokens are encrypted at rest (`data/secret.key`). Sessions are HMAC-signed (`data/session.key`) and last `SESSION_DAYS` (90).
- The admin password locks an IP out for 15 minutes after 8 wrong attempts. **Change admin123** if RxScan is reachable from the internet.
- Receipt photos are processed in memory; with Google sign-in they're stored only in the person's Drive.

## Configuration (.env, all optional)
See [.env.example](.env.example). Admin-only settings can also be changed in the app and are saved in `data/settings.json`.

## Development
- **Build from source:** `docker compose -f docker-compose.yml -f docker-compose.build.yml up -d --build`
- **CI:** pushing to `main` builds, smoke-tests, and publishes `linux/amd64` + `linux/arm64` to `ghcr.io/mstras/rxscan:latest`; a `vX.Y.Z` release publishes `:X.Y.Z` and `:X.Y`.
- **Design:** [docs/mockups](docs/mockups/README.md) has the mockups and the shared stylesheet (`app/static/rx.css`).

See [CHANGELOG.md](CHANGELOG.md).
