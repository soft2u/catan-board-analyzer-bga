# Firefox — build, test, and submit

Target: **Catan BGA Analyzer 0.2.3**, Firefox **desktop 140 or newer**.
This guide prepares the first Firefox listing from the shared Chrome source.
The publisher has confirmed that the Firefox build works. AMO submission
and approval remain separate steps.

## 1. Build the Firefox ZIP

From the repository root on Windows:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\package.ps1 -Browser Firefox
Expand-Archive -LiteralPath .\dist\catan-bga-analyzer-firefox-v0.2.3.zip -DestinationPath .\dist\firefox-test -Force
```

With PowerShell 7 on macOS or Linux, the equivalent build command is:

```powershell
pwsh -File ./scripts/package.ps1 -Browser Firefox
```

Upload **`dist/catan-bga-analyzer-firefox-v0.2.3.zip`** as the extension
package. `manifest.json` is at the ZIP root. The package excludes the tests,
documentation, and store artwork.

The packager combines `manifest.json` with `manifests/firefox.json`. Firefox
uses `background.scripts` instead of Chromium's service worker. The add-on ID
is **`catan-bga-analyzer@soft2u.ro`**; this is the proposed first-submission
identity, not a claim that the ID is registered. Keep it unchanged after the
first accepted submission. The manifest targets desktop Firefox only.
See Mozilla's [background manifest reference](https://developer.mozilla.org/en-US/docs/Mozilla/Add-ons/WebExtensions/manifest.json/background)
and [add-on ID reference](https://developer.mozilla.org/en-US/docs/Mozilla/Add-ons/WebExtensions/manifest.json/browser_specific_settings).

## 2. Test the generated package

1. Open Firefox 140 or newer and enter `about:debugging#/runtime/this-firefox`.
2. Choose **Load Temporary Add-on**, then select
   `dist/firefox-test/manifest.json`. Do not select the repository's Chromium
   manifest.
3. Refresh the BGA page and follow the shared
   [reviewer test flow](../reviewer-instructions.md): test both the popup and
   the floating button on a permitted Classic board.
4. Verify a successful import opens `https://catan.soft2u.ro/map-analytics/…`,
   the board matches the source, and the original BGA game stays unchanged.
5. Check a game iframe, a board without a table ID, and a BGA page without a
   Catan board. Confirm no request to the import endpoint occurs before Send.

Temporary add-ons are removed when Firefox restarts. Temporary installation
also skips some installation-time permission prompts, so it does not verify
the final install/consent experience. See Mozilla's
[temporary installation guide](https://extensionworkshop.com/documentation/develop/temporary-installation-in-firefox/)
and [permission-request testing guide](https://extensionworkshop.com/documentation/develop/test-permission-requests/).

Run Mozilla's validator against the extracted package (requires npm):

```powershell
npx --yes web-ext@10.9.0 lint --source-dir ./dist/firefox-test
```

With `web-ext` 10.9.0, this desktop-140 manifest produces one expected
`KEY_FIREFOX_ANDROID_UNSUPPORTED_BY_MIN_VERSION` warning: Android's built-in
data consent starts at version 142. The linter checks Android even when
`gecko_android` is absent; see [Mozilla issue #3561](https://github.com/mozilla/web-ext/issues/3561).
Keep the AMO listing desktop-only and resolve any other findings. Do not add
Android compatibility merely to suppress this warning. CI fails on validation
errors; it leaves this warning visible.

## Data declarations

The generated manifest declares:

```json
"data_collection_permissions": {
  "required": ["websiteContent", "browsingActivity"]
}
```

`websiteContent` covers the submitted board tiles, number tokens, harbors,
and game metadata. `browsingActivity` conservatively covers the optional BGA
table ID, which identifies the source game page. That table-ID classification
is an interpretation of Mozilla's taxonomy, not a Mozilla ruling specific to
BGA. The extension sends neither the full page URL nor a browsing-history log.

Firefox 140 provides built-in installation consent for these required data
types. The extension still sends only after the user presses Send. Do not
declare `none`: board data leaves the browser. Preserve the existing
[privacy notice](../../PRIVACY.md), including public board storage, the
optional source table ID, import timestamp, and server-retained originating
IP address. Mozilla's [data-consent documentation](https://extensionworkshop.com/documentation/develop/firefox-builtin-data-consent/)
explains the categories and minimum browser version.

## 3. Submit the first public Firefox listing

Open [Submit a New Add-on](https://addons.mozilla.org/developers/addon/submit/distribution)
with the publisher's Mozilla account. Choose **On this site** for an AMO
listing, upload the Firefox ZIP, resolve validation findings, and select
desktop Firefox compatibility. Normal Firefox distribution requires Mozilla
signing; this build command produces an unsigned package.

Use the following existing materials:

| Field | Content |
| --- | --- |
| Name | Catan BGA Analyzer |
| Summary | Import a Classic Catan board from Board Game Arena for analysis. Leaves the BGA board and game state unchanged. |
| Description | Reuse the detailed description from [listing-en.md](../listing-en.md); omit its Chrome dashboard instructions. |
| License | MIT, matching [LICENSE](../../LICENSE). |
| Support website | https://github.com/soft2u/catan-board-analyzer-bga/issues |
| Privacy policy | Paste the current [PRIVACY.md](../../PRIVACY.md) content where AMO requests the policy. |
| Icon and screenshots | [Store icon](../assets/store-icon-128.png) and the existing [screenshots](../assets/); inspect the current AMO previews. |
| Notes for Reviewers | Use [reviewer-instructions.md](../reviewer-instructions.md), with verified test access and the packaging note below. |

Supply the publisher's actual account and contact details. If the chosen BGA
tutorial requires login, provide permitted reviewer access privately in the
dashboard. Complete the listing and use **Submit Version** when ready to
submit. Follow [Mozilla's submission guide](https://extensionworkshop.com/documentation/publish/submitting-an-add-on/)
for the current workflow.

### Source and build note for reviewers

> The runtime JavaScript and HTML are included as readable source, without
> minification, bundling, transpilation, or third-party runtime libraries.
> Packaging copies these files and icons, and generates the Firefox manifest
> from the shared manifest plus `manifests/firefox.json`. Rebuild using
> PowerShell 5.1+ on Windows or PowerShell 7 on macOS/Linux:
> `./scripts/package.ps1 -Browser Firefox`.

Mozilla's [source submission rules](https://extensionworkshop.com/documentation/publish/source-code-submission/)
also cover custom preprocessing. Disclose the generated manifest when answering
the source/build question. A matching source archive can be produced from the
committed version with:

```powershell
git archive --format=zip --output=dist/catan-bga-analyzer-firefox-source-v0.2.3.zip HEAD
```

Use a commit containing the exact source used for the uploaded Firefox ZIP.
Attach that archive in the source-code field when required; it is separate
from the installable runtime package.
