# Catan BGA Analyzer

An unofficial browser extension that reads the visible Classic Catan board on
Board Game Arena (BGA) and opens settlement and opening-pair analysis on
[catan.soft2u.ro](https://catan.soft2u.ro/catan-board-analyzer).

The same source builds packages for Chrome, Firefox desktop 140 or newer,
and Microsoft Edge. Firefox uses a generated browser-specific manifest;
Chrome and Edge use the shared Chromium runtime.

The extension leaves the BGA board and game state unchanged. It does not place
pieces, change resources or numbers, make moves, or automate play. It adds its
own floating control to the page and opens analysis on a separate website only
after the user presses **Send board for analysis**.

> [!IMPORTANT]
> Use this extension only where analysis is permitted. Live strategic
> assistance may conflict with Board Game Arena rules, tournament rules, or
> the expectations of other players. Tutorial, practice, replay, and completed
> game analysis are the safest uses unless BGA and everyone at the table allow
> live assistance. You are responsible for complying with the rules that apply
> to your game.

This project is not affiliated with, endorsed by, or sponsored by Board Game
Arena, Catan GmbH, or CATAN Studio.

## What it does

- Finds the Catan board in the BGA page, including boards rendered inside a
  game iframe.
- Reads the Classic board fields already loaded in the page's game runtime;
  falls back to visible tile, number-token, and harbor elements when needed.
- Normalizes the Classic-board tile order expected by the analyzer.
- Sends the minimal board payload to `catan.soft2u.ro` over HTTPS.
- Opens a shareable analytics page with settlement scoring, opening-pair
  recommendations, resource probabilities, harbor synergy, scarcity, and
  seat-specific advice.
- Supports both the extension popup and an in-page floating action.

The current release supports the standard 19-tile BGA Catan board. Expansion
and custom BGA layouts are not imported.

## Privacy at a glance

The extension sends:

- land-tile coordinates and resource types;
- visible number tokens;
- visible harbor coordinates and types;
- the positive numeric BGA table ID, when available, to link the saved board to its source table;
- fixed identifiers saying the source is BGA and the game is Catan.

The transmitted payload excludes:

- BGA usernames or player names;
- cards, hands, chat, scores, moves, or dice history;
- BGA login cookies, credentials, or authentication tokens;
- the full current page URL or title;
- general browsing history.

The transfer occurs only when you press the analysis button. The payload is
sent as an HTTPS `POST`, without browser credentials or a referrer. It is
briefly passed between extension pages in a URL fragment, removed before the
network request, and never placed in the destination URL or query string.

The table number is read from the selected game frame or the BGA page's `table`
parameter. Only the numeric ID is sent, not the URL or its other parameters.
It can link back to the original BGA table and information visible there. Boards
without a usable table ID can still be imported. Version 0.2.0 did not send table
IDs, so older saved imports cannot recover that information automatically.

The service saves the imported board as a public, shareable analytics page.
The website retains the import timestamp and originating IP address as
described in [PRIVACY.md](PRIVACY.md) and the
[website privacy notice](https://catan.soft2u.ro/tournaments/privacy). Optional
website analytics are controlled by the consent banner on
`catan.soft2u.ro`; the extension does not alter that choice.

## Install from GitHub

These instructions are for development and manual installations from source.
Store installations and their automatic updates are managed separately by
each browser's store.

### Chrome

1. Download the repository with **Code → Download ZIP**, then extract it to a
   permanent folder. Alternatively, clone it with Git:

   ```powershell
   git clone https://github.com/soft2u/catan-board-analyzer-bga.git
   ```

2. In Chrome, open `chrome://extensions/`.
3. Enable **Developer mode** in the upper-right corner.
4. Select **Load unpacked**.
5. Select the folder containing `manifest.json` (not its parent folder).
6. Optionally pin **Catan BGA Analyzer** from Chrome's Extensions menu.
7. Refresh any BGA tab that was already open.

Chrome displays a developer-mode warning for manually installed extensions.
That is expected for unpacked GitHub installations.

### Firefox desktop

Build the Firefox package from the repository root:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\package.ps1 -Browser Firefox
```

Extract `dist/catan-bga-analyzer-firefox-v0.2.4.zip` into a separate folder.
In Firefox 140 or newer, open `about:debugging#/runtime/this-firefox`, choose
**Load Temporary Add-on**, and select that folder's `manifest.json`. Refresh
open BGA tabs. Load the generated Firefox manifest; the repository root
manifest is the Chromium version.

This temporary installation lasts until Firefox restarts. Normal distribution
requires Mozilla signing. See the [Firefox guide](store/firefox/README.md) for
testing and AMO submission, and Mozilla's
[temporary installation documentation](https://extensionworkshop.com/documentation/develop/temporary-installation-in-firefox/).

### Microsoft Edge

Build with `-Browser Edge`, then extract
`dist/catan-bga-analyzer-edge-v0.2.4.zip`. Open `edge://extensions/`, enable
**Developer mode**, choose **Load unpacked**, and select the extracted folder
containing `manifest.json`. Refresh open BGA tabs.

The [Edge guide](store/edge/README.md) covers testing and Partner Center
submission. Microsoft's
[sideloading instructions](https://learn.microsoft.com/en-us/microsoft-edge/extensions/getting-started/extension-sideloading)
describe local installation and reloading.

### Updating a GitHub installation

1. Replace the local files with the new release, or run `git pull`. Rebuild and
   extract the appropriate package when using a generated package installation.
2. Open `chrome://extensions/`, `edge://extensions/`, or Firefox's
   `about:debugging#/runtime/this-firefox`.
3. Press **Reload** on the Catan BGA Analyzer card. Reload a temporary Firefox
   add-on with **Load Temporary Add-on** if Firefox has restarted.
4. Refresh open BGA pages.

Unpacked extensions do not update automatically.

## Usage

1. Open a BGA Catan tutorial, practice table, replay, completed game, or other
   page where analysis is permitted.
2. Wait until the complete board is visible.
3. Before sending, read the notice explaining public board storage, optional
   table identity, and administrator inspection for import support and diagnostics.
4. Start the import in either way:
   - press the floating **Send board for analysis** button; or
   - open the extension popup and press **Send board for analysis**.
5. A new tab briefly shows the secure handoff page and then opens the
   `catan.soft2u.ro` map analytics page.

Sending consents to that specific inspection of the submitted board and table
ID. Anyone with the resulting board link can view its analysis. Do not submit
a board you want to keep private. The extension makes no changes to the source
BGA board or game state.

The imported analytics board is shown in BGA orientation so its positions are
easier to compare with the source board, while number tokens remain readable.

### Toolbar shortcuts

The popup checks the active tab locally. On a BGA tab, it shows the data
you can send and waits for **Send board for analysis**. On other sites it
offers **Open Catan on BGA**. If you already have a board open but see this
prompt, check that the extension has site access and refresh the BGA tab.

Use **[catan.soft2u.ro](https://catan.soft2u.ro/)** for the web tools or
**[Android app](https://play.google.com/store/apps/details?id=ro.soft2u.hexsettler)**
for the Google Play listing. The QR button shows the same Play link for
scanning on a phone. Opening the popup or QR code sends no board data.
Neither shortcut includes a board or table ID.

## Permissions

| Permission | Why it is needed |
| --- | --- |
| `scripting` | Reads board state in BGA's page execution context, including game iframes. |
| `https://boardgamearena.com/*` | Runs the board reader on BGA pages. |
| `https://*.boardgamearena.com/*` | Supports BGA game frames hosted on subdomains. |
| `https://catan.soft2u.ro/*` | Posts the selected board to the analyzer and follows its result redirect. |

The extension does not request the broad `tabs`, browsing-history, cookies,
storage, downloads, or `<all_urls>` permissions.

The Firefox package also declares `websiteContent` and `browsingActivity`
for the browser's built-in data consent. These describe the board and source
table information sent to the analyzer; they do not grant additional access
to browsing history. See the [Firefox data declarations](store/firefox/README.md#data-declarations).

## How the import works

```text
User action
  → content.js requests the visible board
  → background.js inspects all BGA frames in the MAIN execution world
  → content.js creates the minimal normalized payload
  → import.html/import.js POST it over HTTPS
  → catan.soft2u.ro validates and saves the board
  → the service redirects to /map-analytics/{map-hash}
```

Runtime data is preferred because it is stable across visual themes. If BGA's
runtime object is unavailable, the extension falls back to reading visible
Catan tile and harbor elements from the DOM. Business logic and scoring remain
on `catan.soft2u.ro`; the extension does not duplicate the analyzer.

## Troubleshooting

### “Receiving end does not exist” or “No receiver”

The BGA tab was probably open before the extension was installed or reloaded.
Refresh the BGA page and try again.

### “No Catan board found”

- Wait until the complete board finishes loading.
- Confirm the page is a Catan game or tutorial.
- Refresh the page after updating the extension.
- If BGA changed its board markup or runtime data, open a GitHub issue with the
  browser version, BGA page type, and the exact error. Do not include private
  game data, cookies, or credentials.

### The extension finds fewer than 19 tiles

The release supports only the standard Classic 19-tile board. Make sure every
tile is visible and loaded. Expansion or custom layouts are not currently
supported.

### The handoff page reports a service error

Confirm that `https://catan.soft2u.ro` is reachable. Privacy or network tools
must allow a first-party HTTPS request to that domain. The extension never
needs access to BGA cookies for this request.

### The extension is installed but no floating button appears

Use the extension popup instead. Also verify that the current URL is a BGA
Catan page and refresh after installing or reloading the extension.

## Development

Requirements:

- Google Chrome, Microsoft Edge, or Firefox desktop 140 or newer;
- Node.js 20 or newer for the tests;
- PowerShell 5.1 or newer to build the release archive.

No npm install is required. The repository has no third-party runtime
dependencies.

Run validation from the repository root:

```powershell
node --check background.js
node --check content.js
node --check popup.js
node --check import.js
node --test background.test.js content.test.js import.test.js
node -e "JSON.parse(require('fs').readFileSync('manifest.json', 'utf8'))"
powershell -ExecutionPolicy Bypass -File .\scripts\package.test.ps1
```

Build a deterministic archive for the target browser:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\package.ps1 -Browser Firefox
powershell -ExecutionPolicy Bypass -File .\scripts\package.ps1 -Browser Edge
powershell -ExecutionPolicy Bypass -File .\scripts\package.ps1 -Browser All
```

On macOS or Linux with PowerShell 7 installed, use
`pwsh -File ./scripts/package.ps1 -Browser Firefox` (or `Edge` / `All`).
Omitting `-Browser` retains the existing Chrome build behavior.

| Target | Archive |
| --- | --- |
| `Chrome` (default) | `dist/catan-bga-analyzer-v<version>.zip` |
| `Firefox` | `dist/catan-bga-analyzer-firefox-v<version>.zip` |
| `Edge` | `dist/catan-bga-analyzer-edge-v<version>.zip` |

Each ZIP contains only the runtime files and icons, with `manifest.json` at
its root. Firefox replaces the service worker declaration with
`background.scripts` and adds its stable add-on ID, minimum version, and data
declarations from `manifests/firefox.json`. The shared source manifest stays
unchanged. Extract the browser's ZIP to test exactly what will be submitted.

## Repository layout

| File | Purpose |
| --- | --- |
| `manifest.json` | Manifest V3 metadata, permissions, hosts, and CSP. |
| `manifests/firefox.json` | Firefox manifest overrides applied during packaging. |
| `background.js` | Cross-frame MAIN-world extraction and tab creation. |
| `content.js` | UI, normalization, payload minimization, and messaging. |
| `popup.html`, `popup.css`, `popup.js` | Toolbar popup, shortcuts, and user-triggered analysis. |
| `import.html`, `import.js` | Credential-free HTTPS POST handoff. |
| `*.test.js` | Focused extraction, minimization, and handoff tests. |
| `scripts/package.ps1` | Chrome, Firefox, and Edge release ZIP builder. |
| `scripts/package.test.ps1` | ZIP contents, browser manifests, and repeatable-build checks. |
| `store/firefox/`, `store/edge/` | Browser-specific installation and publication guides. |

## Backend contract

The extension sends `POST https://catan.soft2u.ro/import-from-bga` with
`Content-Type: application/json` and a body shaped like:

```json
{
  "source": "boardgamearena",
  "game": "catan",
  "variant": "classic",
  "table_id": "937714674",
  "map": {
    "tiles": [
      {
        "index": 0,
        "x": 1,
        "y": 2,
        "type": 3,
        "dice_value": 5
      }
    ],
    "harbours": [
      {
        "x": 0,
        "y": 3,
        "z": "S",
        "type": 5
      }
    ]
  }
}
```

On success the service redirects to an HTTPS URL under
`/map-analytics/{map-hash}`. The extension rejects an unexpected protocol,
host, or destination path.

`table_id` is optional: a positive decimal string of at most 20 digits, without
leading zeroes. The live service stores it as `setup_data.bga.table_id` for source
links and import analytics. Missing IDs are omitted rather than guessed from
player IDs, replay archive numbers, or timestamps.

## Publishing a release

Version **0.2.4** updates the toolbar popup and companion links.
Use the [existing Chrome Web Store item](https://chromewebstore.google.com/detail/catan-bga-analyzer/nnobmfjncboogmcfpppnhjceomifgafl)
when publishing a Chrome update. Firefox and Edge packaging and submission
guides were added in **0.2.3**.
The shared listing and Chrome preparation materials in [store/](store/)
were introduced in **0.2.2** and remain available:

- [Firefox: test and publish on AMO](store/firefox/README.md)
- [Edge: test and publish through Partner Center](store/edge/README.md)
- [English listing](store/listing-en.md)
- [Privacy and permission declarations](store/privacy-declarations.md)
- [Reviewer instructions](store/reviewer-instructions.md)
- [Submission checklist](store/submission-checklist.md)

Use the matching browser guide to verify the exact ZIP, current privacy URL,
screenshots, publisher details, and behavior before submitting. The Chrome
preparation checklist records its own version-specific work. Store approval
is managed separately for each browser. This project does not claim approval or
affiliation from BGA.

1. Update `version` in `manifest.json`.
2. Add the release notes to [CHANGELOG.md](CHANGELOG.md).
3. Run all validation commands.
4. Build the browser ZIPs with `scripts/package.ps1 -Browser All`.
5. Inspect and load each browser's package for a final test in that browser.
6. Create a signed Git tag such as `v0.2.4`.
7. Create a GitHub Release and attach the generated ZIPs.

Building a ZIP does not submit it to a store or sign the Firefox add-on.
Submit each target through its own store account; retain the Firefox add-on ID
after its first submission. Browser-store listings provide normal installation
and updates. GitHub ZIPs are development packages, including temporary
installation in Firefox until a Mozilla-signed version is available.

## Contributing and security

See [CONTRIBUTING.md](CONTRIBUTING.md) before opening a pull request. Report
security or privacy issues privately using [SECURITY.md](SECURITY.md), not in a
public issue.

## License

Released under the [MIT License](LICENSE).
