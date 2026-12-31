# RC Portal – frontend

Web app (PWA) for Road Captains and members: monthly technical inspection of the club's bikes (main purpose),
plus calendar with sign-up, Wolfpack/Camino, phone list, RC book/Blog, handbook and documents.
Live at **rcportal.mooo.com** (GitHub Pages from this repo, `CNAME`).

**This repo is public.** Never put sheet IDs, calendar IDs, phone numbers, member data or the club fonts here.
The Apps Script backends live in the **private** repo `lerstein/rcportal-backend` – read its `CLAUDE.md` before any backend change.

## Layout

- `index.html` – the whole app (HTML, CSS, JS in one file). Texts in `TXT.no` / `TXT.en` / `TXT.fi` (Finnish, Dec 2026) / `TXT.ru` (Russian, Dec 2026); the user picks the language (a Russian phone starts in Russian).
  A new text needs all four. `velgSprak(en, no, fi, ru)` (ru falls back to en) for the few texts outside `TXT`; `lokal()` gives the number/date locale.
  The backends only know `no`/`en`, so Finnish and Russian users get backend messages in English (`api()` sends `lang: 'en'` for anything but `no`).
- `KLUBBER` (top of the script) – one entry per club, each with its own backend `/exec` URL:
  `bmc` Bandidos MC Norway, `cmc` Camaradas MC, `imc` Inmortales MC. There is no club picker:
  login tries the clubs in turn (last used first). `tekst` rewrites wording per club (Wolfpack → Camino, RC book → Blog, Road Captain → Road King for CMC).
  **Name:** Bandidos (bmc, also the default before login) calls the app **BMC Portal** (Dec 2026): `tekst` rewrites «RC Portal», an inline script in `<head>`
  sets title, apple title, `manifest-bmc.webmanifest` and `icon-bmc-*.png`; wordmark `bmcportal(-topp).png`. CMC and IMC keep «RC Portal».
  `klubbTekster()` runs at load – anything it uses (e.g. `SPRAK`) must be declared above it, or clubs with `tekst` crash at start.
- `api(action, data)` – POST to the active club's backend. Every action must exist in all three backends,
  or the frontend must cope with it missing.
- `haandbok/` – images for the hand-signal / pack-riding handbook (kept in English).
- `sw.js`, `manifest.webmanifest`, `icon-*.png` – PWA install; logos and wordmarks per club.

## Decisions to keep

- Keep the app simple – many members are not tech-savvy. Main purpose is inspection and follow-up; the rest are add-ons.
- No automatic messages to ordinary members; RCs send messages manually.
- Scale: 0 OK, 1 Bør utbedres, 2 Kjøreforbud. Season April–October (April self-declaration, May full inspection, June–October quick inspection).
- «Medlemmer» has a country picker for admins (`medlLander`, `medlLand`): Norway = `S.d.brukere` + `visBruker`, abroad = `UTL` (`utlandOversikt`) + `visUtRediger`. Members abroad are in `S.d.utBrukere` for admins in Norway; look people up with `finnMedlem`.
- «Dokumenter» on phones: `filLastNed` opens the share sheet (`kanDeleFil`/`delFil`), a plain download only on PC (2026-12-31).
- Compression and security headers for portal/mail on Hetzner are in the `.htaccess` that `tools/deploy-portal.sh` writes.
- Mail attachments on phones: images open in an overlay (`visVedleggBilde`), PDF/video from the other host (`utenforApp`, portal ↔ mail) so iOS shows its browser sheet with Done, the rest goes to the share sheet (`delVedlegg`). Never open a same-origin file in a «new window»: in a Home Screen app it covers the app with no way back.
- Chapter calendar: `land: 'avd'` in `rettigheter.arrangement` and on its events; `arrInfo` / `arrKunAvd` tell that only the chapter has access.
- Country calendars (Finland, Serbia): `rettigheter.arrangement` from `kalender` decides who sees the edit buttons (`visArrListe`, `visArrSkjema`). Start time without end time is saved as 23:59 and shown without an end.
- Calendar: Jubileer and Bursdager are markers (no sign-up). Every other event has sign-up with Deltar/Kanskje/Avslår,
  and members who answer Deltar can add guests (stepper appears only after Deltar).
- Chapter calendars are visible only to that chapter (enforced in the backend). Camaradas never sees Eastside (Bandidos Fredrikstad).
- Installed from the browser (home screen/Dock); no App Store.
- The app opens on Kalender (first tab) – it is what most members use.
- RC/officer and secretaries (position in the phone list) can answer events for members of their own chapter; admin for anyone.
  Admin registers attendance (Kalender → Oppmøte, or the button in an event). Vaktlister: button on the calendar when the backend sends lists.

## Working on it

1. Make the change in `index.html`, check the script parses (e.g. `node -e "new Function(...)"` on the `<script>` block).
2. If it needs backend changes, do those first in all affected backends (see `rcportal-backend/CLAUDE.md`) – the frontend must not call an action that isn't deployed.
3. Commit and push to `main`; GitHub Pages updates within a minute or two.
   Then run `sh tools/deploy-portal.sh`: it publishes the same files to **portal.bmcatlantic.eu** (repo `lerstein/bmcportal`)
   and **mail.bmcatlantic.eu** (repo `lerstein/bmcmail`) – never edit those repos by hand. bmcatlantic.eu itself is the
   repo `lerstein/bmcatlantic` (a black page with the BMC ATLANTIC wordmark, no links to portal or mail – on purpose).
   DNS for bmcatlantic.eu is at Domene.no (DNS Manager).
   **Hosting moved to the Hetzner web hotel on 2026-12-08** (Webhosting L, konsoleH, server www58.your-server.de, IP 213.133.104.58):
   DNS @ and www = A 213.133.104.58, portal and mail = CNAME bmcatlantic.eu. Folders: `public_html` = bmcatlantic.eu,
   `public_html/portal` and `public_html/mail` = the subdomains (blocked as bmcatlantic.eu/portal and /mail by .htaccess).
   `deploy-portal.sh` rsyncs the app there over ssh (host `bmcatlantic` in Magnus's ~/.ssh/config, key ~/.ssh/bmcatlantic, user gbknry, port 222)
   with an .htaccess (http → https, no-cache for html/js). Let's Encrypt certificates in konsoleH → SSL/HTTPS (all three; renewed by Hetzner –
   check they renew, the DNS is external). The GitHub Pages copies (bmcportal, bmcmail, bmcatlantic) are kept as a fallback:
   to go back, point the DNS at GitHub again (A 185.199.108.153, CNAME lerstein.github.io).
   HTTPS is on (GitHub certificates, «Enforce HTTPS»). If a certificate is ever stuck at «none»: remove and re-add the custom domain with
   `gh api -X PUT repos/lerstein/<repo>/pages --input -` and a JSON body `{"cname": null | "<domain>", "source": {"branch": "main", "path": "/"}}`
   (the `-f cname=…` form answers 404).
4. Verify on rcportal.mooo.com in Magnus's Chrome (Claude in Chrome), e.g. `await api('kalender')` in the console.

## Login lasts until the app is closed (Bandidos, Dec 2026)

Magnus: «always log out when the app is closed». For KLUBB bmc (`OKT`) the token lives in **sessionStorage** (`hentToken`/`lagreToken`), which
the browser empties when the tab / home-screen app is closed for good (not when it only goes to the background). A start without a session
also removes `tk_token`, `tk_data` and `tk_bok` from localStorage. CMC/IMC keep the 90-day login in localStorage. Arriving from rcportal.mooo.com
with `#flytt` keeps that login for the session (`FLYTTET_NA`).
Own name: a member without edit rights can change their own name on their profile (`endreMittNavn`, BMC only) – Norway: Brukere + phone list,
abroad: «Utland».

## Mail-only mode

`MAILMODUS` (hostname `mail.*`, or `?mailmodus` for testing): login (with language buttons), then only Meldinger –
the inbox is the start page with no back button, «Logg ut» in its header and language buttons at the bottom.
On the portal, `?post` opens Meldinger once after login.
Recipient search in New message (`mldSokOppsett`): suggestions while typing, every word must match name, nickname, position (phone-list
Status), app role or chapter. Nicknames are set on the member profile (visBruker – own profile, or admin/RC for others; `lagreKallenavn`, BMC only – the field shows
only when the backend sends `kallenavn` on users); they show in the phone list as «nickname».
Several recipients (Dec 2026, bmc v57): New message has recipient chips (`NY.mot` = [{ type: person|avdeling|alle, til, navn }]) filled from the
search or the «Legg til fra listen…» dropdown (groups = chapters/all the user may send to). Messages have Svar, Svar alle (`svarAlleMot`:
sender + other recipients, groups only where allowed) and Videresend (quoted text, `videresendFra` brings the attachments).
Conversations (Dec 2026, Magnus): a reply stores `svarPa` = the first message (`traadRot`); Inbox and Sent show one row per conversation
(`traader()`: names, count, latest text), opening it shows every message oldest first (all marked read), the reply form lists the earlier
messages under it, and delete hides the whole conversation. Frontend only – the mail server already had `svar_pa`.
Read/unread (Dec 2026): unread rows have a lighter card, orange edge, dot, «NY» badge and orange time; read rows are muted. In a conversation the
messages that were unread when it was opened are marked «NY» (`TRAAD_NYE`). «Merk som ulest» = mail server action `ulestMelding` (newest inbox message).
Spell check + translation (Dec 2026, Magnus): `staving()` (not `skriv` – that name is a local in visBokPost) adds spellcheck/autocorrect/lang (nb/en/fi) to the mail subject/text, RC book fields,
inspection notes and photo comments – the device's own red underlines. Translation via DeepL on the mail server (`oversett`): «🌐 Oversett» under
every received message in a conversation (`OVERS`, toggle «Vis original»), and «Oversett teksten til …» under the text in New message
(subject + text, «Angre oversettelsen» restores `NY.foer`).
Watermark (Dec 2026, Magnus): an opened conversation is covered by `vannmerke()` – the reader's name, phone and date repeated diagonally
(SVG in `--vm`, `.vannmerke::after`, no clicks blocked). Screenshots can't be blocked in a web app; this makes them traceable. The same `.vannmerke` blocks select/copy/long-press/drag
(capture listeners) and is hidden when printed; also on the earlier messages under the reply form. Translation is hidden
until the mail server has a DeepL key (`meldinger` sends `oversett`).
The Christmas decorations (julepynt) were removed in Dec 2026 at Magnus's request.

## Meldinger (internal mail)

Envelope button in the header (next to the phone list), shown only when the backend sends `meldingerUlest` in `hentData` (BMC only so far, Dec 2026).
Closed system: messages only between logged-in users of the same club backend – nothing is e-mailed or comes in from outside.
Anyone can write to anyone; RC/officer/president/secretary can send as their chapter; admin and officer to any chapter and to all chapters.
Backend actions `meldinger`, `sendMelding`, `lesMelding`, `skjulMelding`, `hentVedlegg`, `ulesteMeldinger` (see `rcportal-backend/CLAUDE.md`).
Since 2026-12-08 BMC's messages live on the Hetzner mail server: when `hentData` sends `mailServer`, `mailApi()` posts those actions there
(same origin `/api/` on *.bmcatlantic.eu). Old attachments (`gs`) are still fetched from the Apps Script backend.
Attachments: max 5, 10 MB each, 15 MB total (`VEDLEGG`). The open app checks for new mail every minute and when it comes back on screen
(toast, count on the envelope, `setAppBadge` on the app icon where supported). Push notifications (Dec 2026): a «🔔 Varsle meg om nye meldinger» card on top of Meldinger (`pushKort`, actions `pushPa`/`pushAv`) subscribes via the
Hetzner mail server (`pushNokkel`, `pushAbonner`, `pushAvslutt`); `sw.js` shows the notification and opens `?post` on click. iPhone: only when the app
is added to the Home Screen (iOS 16.4+).

## RC-bok speed (Dec 2026)

Every book opened is kept in `BOKER` (avd|år); the own chapter's current year also in localStorage `tk_bok` (cleared at logout).
`visRcBok` draws from memory at once; the month's calendar suggestions (`FORSLAG`, avd|måned) and fresh data (older than 60 s) are fetched
in the background and the page is redrawn if the same book and month are still showing. Server time for `rcBok` is ~80 ms.

## Group mail via the Secretary, folders, star, archive (Dec 2026, Magnus)
- A message to a group (chapter, Alle, Alle – <land>, position groups) reaches only each covered chapter's contact – Secretary
  (Sec, Sec/Treas, El Secretario…), else President, else Vice President – plus admins (Norwegian admins: all; admins abroad: their countries).
  Exception: writing to your **own** chapter reaches everyone in it. Persons get it themselves. Decided at send time on the mail server (`fordel`, table `mottak`).
- The contact sees «↪︎ Send videre til <avdeling>» on such a message (`videreAvd` from the server) → forward prefilled to the own chapter.
- Compose shows `m_gruppeInfo` when a group other than the own chapter is chosen.
- Folders/⭐/archive are per user and conversation (the thread's first message): `MLD.mapper`, `MLD.samtaler[rot]`; actions `mappe`, `samtale`.
  `MLD_DEL` = inn | sendt | viktig | arkiv | m:<id>; the «Mapper og arkiv» select in the inbox, «Endre mapper» = `visMapper`.
  An archived conversation returns to the inbox when a newer message arrives (arkiv time < last message).
- Search (Dec 2026): field «Søk i meldinger, filer og mapper» in the inbox (`MLD_SOK`). Every word must match subject, text, sender,
  recipients or an attachment name (`sokNorm`, accents ignored), across inbox, sent, folders, archive and starred; hits show where they lie
  (`mldSted`) and the passage with `<mark>` (`mldUtdrag`). Local hits at once, then mail-server `sokMeldinger` adds older messages (beyond the 200).
- More mail features (Dec 2026, Magnus): **read by** (`lestAvHtml` under own messages, from `sendt[].lestAv` [{ n, l }]) and **recall**
  (`trekkTilbake`, sender only – gone for everyone); **drafts** saved while writing (`utkastLagre`: 1.5 s after a change, at once when the app
  goes to the background; only after the user changed something – `NY.endret`; files are not kept; `MLD_DEL` 'utkast'; sending deletes it via `utkastId`);
  **trash** (delete = `skjulMelding` → `MLD.papirkurv` for 30 days, «Gjenopprett» = `gjenopprettMelding`; no confirm any more);
  **urgent** (`NY.haster` checkbox → red edge/badge, unread urgent conversations on top of the inbox, push «🔴 HASTER – name»);
  **select several** (`MLD_VELG` Set of conversation ids: mark read / archive / delete); **signature** (`MLD.signatur`, «✍️ Signatur» in the folder
  menu, `medSignatur` puts it under new messages, replies and forwards). The textarea starts with a line break on purpose (the browser drops the first one).
- Sender with title (Dec 2026): `mldFra` = «Name (position) · Chapter» from `MLD.personer[].status` (`tittelFor`; plain Member/Medlem left out) – lists, conversations, forward header.
- Print (Dec 2026, Magnus – many print before meetings): «🖨 Skriv ut» in a conversation (`skrivUtSamtale`) fills `#utskrift` (body.skriver):
  «CONFIDENTIAL – DESTROY AFTER USE» on top and at the foot of every page, «Printed by name · phone · time», and an inline-SVG watermark
  (CONFIDENTIAL + reader + time) fixed over every page – inline SVG so it prints without background graphics. Attachments are listed by name only.
  Printing the screen any other way (⌘P) still leaves the messages out (`.vannmerke` is hidden in print).
