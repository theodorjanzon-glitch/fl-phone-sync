# FL Phone Sync

Save a project in FL Studio and the latest version is on your phone a minute later, saved on the phone so it plays without internet too.

## What your users do

| Where | Steps |
|---|---|
| Mac | Download **FL-Phone-Sync-Mac.dmg** (or the Intel version for older Macs), open it and drag **FL Phone Sync** into **Applications**. Open it, click **Sign in with Google**. That's it: it starts with the Mac and runs in the background. |
| Windows | Download **FL-Phone-Sync-Windows.exe**, run it, click **Sign in with Google**. |
| Phone | Scan the QR code the computer app shows (or open the link), click **Sign in with Google** with the same account, then **Add to Home Screen** (iPhone: Share → Add to Home Screen; Android: ⋮ → Install app). |

No accounts to create, no settings, no keys. Signing in to the same Google account on both is what connects them: the computer uploads to a folder called **FL Phone Sync** in that account's Google Drive, and the phone app downloads every track from it and **keeps all of them on the phone**. The app can only see files it created itself, never the rest of anyone's Drive. Users don't cost you anything, since tracks are stored in their own Drive.

---

## What you do once (as the developer, ~20 minutes)

Everything is built and hosted for free by GitHub. You never build on your own computer, and you don't need a Mac to make the Mac app.

### 1. Put the code on GitHub
This repository (`theodorjanzon-glitch/fl-phone-sync`). Everything below happens on github.com and in the Google Cloud console.

### 2. Create the Google keys
1. Go to <https://console.cloud.google.com>, create a project called "FL Phone Sync".
2. **APIs & Services → Library → Google Drive API → Enable.**
3. **Google Auth Platform → Get started** (older consoles call it *OAuth consent screen*): app name "FL Phone Sync", your email, Audience **External**, finish.
4. **Data Access → Add or remove scopes:** add `.../auth/drive.file` and save.
5. **Audience → Publish app** (status *In production*). `drive.file` is a non-sensitive scope, so this is a self-serve click, not a Google review. Don't skip it: in *Testing* mode, sign-ins stop working after 7 days.
6. **Clients → Create client → Desktop app.** Note the client ID and client secret.
7. **Clients → Create client → Web application**:
   - *Authorized JavaScript origins:* `https://theodorjanzon-glitch.github.io`
   - *Authorized redirect URIs:* `https://theodorjanzon-glitch.github.io/fl-phone-sync/` (with the slash at the end)

   Note the client ID.

Both clients must be in this same Google project; that's what lets the phone see what the computer uploaded.

### 3. Give the keys to GitHub
Repository **Settings → Secrets and variables → Actions → New repository secret**:

| Name | Value |
|---|---|
| `GOOGLE_DESKTOP_CLIENT_ID` | Desktop client ID |
| `GOOGLE_DESKTOP_CLIENT_SECRET` | Desktop client secret |

The Web client ID isn't secret (every visitor's browser sees it), so it's written straight into `webapp/index.html` (`const CLIENT_ID`). A `GOOGLE_WEB_CLIENT_ID` secret, if you add one, replaces it when publishing.

### 4. Turn on the phone app
Repository **Settings → Pages → Build and deployment → Source: GitHub Actions**. Then **Actions → Publish phone app → Run workflow**. The app goes live at `https://theodorjanzon-glitch.github.io/fl-phone-sync/` and updates itself whenever `webapp/` changes on `main`.

### 5. Build the computer apps
Push a tag like `v1.0.0` (or **Releases → Draft a new release**, new tag `v1.0.0`, publish). GitHub builds and attaches, in about 10 minutes:

| File | For |
|---|---|
| `FL-Phone-Sync-Mac.dmg` | Macs with Apple Silicon (M1 and newer) |
| `FL-Phone-Sync-Mac-Intel.dmg` | Older Intel Macs |
| `FL-Phone-Sync-Windows.exe` | Windows |

The download buttons on the phone app's page always point to the newest release, so that page doubles as your download site. Release again after changing the Google keys: the computer app gets them at build time.

### 6. Mac signing (optional, removes the "Open Anyway" step)

Without signing, the Mac app works, but the first time it's opened macOS says it can't check it. Users then open **System Settings → Privacy & Security**, scroll down and click **Open Anyway** (once). The phone app's download page tells them this.

To make it open with a normal double-click:

1. Join the **Apple Developer Program** (99 USD/year) at <https://developer.apple.com/programs/>.
2. In Xcode or the developer website, create a **Developer ID Application** certificate. Export it from Keychain Access as a `.p12` file with a password.
3. Create an **app-specific password** at <https://account.apple.com> (Sign-In and Security → App-Specific Passwords).
4. Add these repository secrets:

| Name | Value |
|---|---|
| `MAC_CERT_P12_BASE64` | The `.p12` file as base64 (`base64 -i cert.p12 \| pbcopy` on a Mac) |
| `MAC_CERT_PASSWORD` | The `.p12` password |
| `MAC_SIGN_IDENTITY` | e.g. `Developer ID Application: Your Name (TEAMID)` |
| `APPLE_ID` | Your Apple ID email |
| `APPLE_TEAM_ID` | Your 10-character team ID |
| `APPLE_APP_PASSWORD` | The app-specific password |

The next release is then signed and notarized by Apple automatically.

Windows is milder: unsigned apps show "Windows protected your PC" with **More info → Run anyway**.

## Launch checklist

| # | Step | Cost |
|---|---|---|
| 1 | Google project published to production, both clients created (step 2) | Free |
| 2 | Secrets + Pages (steps 3–4), **Publish phone app** run is green | Free |
| 3 | Release `v1.0.0` (step 5), **Build computer app** run is green | Free |
| 4 | Real test on a Mac: install, sign in, save a project in FL, check it plays on the phone | – |
| 5 | Optional: Apple signing (step 6) | 99 USD/year |
| 6 | Share the phone app link – it's also the download page | – |

---

## How syncing works

| Step | What happens |
|---|---|
| You save in FL | The app notices the `.flp` changed and waits 20 seconds in case you save again. |
| Change check | It compares a fingerprint of the file, so saving without changes does nothing. Autosaves and the `Backup` folder are ignored. |
| Render | When FL Studio is closed, it renders the project in the background with FL's command-line renderer (`/R /Ewav` on Windows, `-R -Ewav -F<folder>/` on a Mac). |
| Encode | WAV → **AAC 256 kbps (.m4a)**, about 2 MB per minute. FLAC (lossless) is an option in Settings. |
| Upload | The track on Drive is updated rather than duplicated, so Drive keeps older uploads as versions (about 30 days). The phone shows them under **Versions**. If the upload fails (no internet), the encoded file waits and is uploaded later without opening FL again. |
| Every 5 minutes | A full folder check catches anything missed, including changes made while the computer app was closed. |
| On the phone | Opening the app checks for new tracks and downloads every new or changed one onto the phone (**Keep every track on this phone**, on by default). Old versions and deleted tracks are cleaned up automatically. |

First run renders only projects changed in the last 30 days. **Settings → Render all projects** does the rest.

**Export folder:** anything exported from FL into `Music/FL Phone Sync` is uploaded too. If FL Studio can't render automatically on a Mac, the app notices within 5 minutes, turns automatic rendering off and tells the user to export into this folder instead.

## Good to know

- **First-launch permission on Mac.** macOS asks whether FL Phone Sync may access the Documents folder (where FL keeps projects). Users need to click **Allow**.
- **Run it from Applications on a Mac.** Opened straight from the disk image or Downloads, macOS runs it from a temporary copy and it can't start with the Mac; the app shows a reminder.
- **Phone sign-in lasts an hour.** That's Google's rule for web apps. The phone app renews it by itself each time it's opened (a quick hop to Google and back), and saved tracks always play, signed in or not.
- **Storage on the phone.** Tracks are kept in the phone app's storage (about 2 MB per minute of music). The menu shows how much is used; turn off **Keep every track on this phone** to only keep tracks you've played.
- Closing the computer app's window keeps it syncing in the background. **Settings → Quit** stops it.

## Automatic testing on Mac and Windows

Every push to GitHub runs **Actions → Test on Mac and Windows** on real Apple Silicon Mac, Intel Mac and Windows machines:

| Step | Checks |
|---|---|
| 1 | 14 engine tests: autosave/Backup filtering, paths with spaces, render → encode → upload with a fake FL Studio, Mac `-R -Ewav -F` switches, unchanged saves skipped, real changes update the same Drive file, failed uploads retried without re-rendering, old projects skipped on first run, waiting while FL is open, export folder + FLAC, start-at-login on/off, builds without Google keys, finding FL inside the Mac app bundle, Mac fallback when FL can't render |
| 2 | Opens the real window from source, encodes a test tone, screenshots both screens |
| 3 | Builds the app exactly like a release (`desktop/mac/build_app.sh` on Mac) |
| 4 | Launches the built app and does the same checks, which proves the packaged app (including ffmpeg) works |
| 5 | Mac: makes the `.dmg`, mounts it and checks the app inside is intact |

A phone-app job also checks that the web app's code parses. A green check means everything passed. Screenshots and test disk images are under **Artifacts** at the bottom of each run. Run the engine tests yourself with `cd desktop && python -m pytest -v`.

What it can't test: real FL Studio rendering (FL can't be installed on GitHub's machines) and Google sign-in (needs a real person to click). Try those once by hand on a real Mac.

## Running from source (for development)

```bash
cd desktop
pip install -r requirements.txt
python flsync.py
```
Fill in `desktop/config.py` (or drop a `client_secret.json` next to `flsync.py`) and the client ID at the top of `webapp/index.html`. Test the phone app locally with `cd webapp && python -m http.server 8000`, after adding `http://localhost:8000` to the web client's authorized JavaScript origins and `http://localhost:8000/` to its redirect URIs.
