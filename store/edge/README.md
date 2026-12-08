# Microsoft Edge — build, test, and submit

Target: **Catan BGA Analyzer 0.2.3** for Microsoft Edge. Complete the
[Firefox preparation](../firefox/README.md) first, then use this guide for
the separate Edge listing. The publisher has confirmed that the Edge build
works. Store submission and approval remain separate steps.

## 1. Build the Edge ZIP

From the repository root on Windows:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\package.ps1 -Browser Edge
Expand-Archive -LiteralPath .\dist\catan-bga-analyzer-edge-v0.2.3.zip -DestinationPath .\dist\edge-test -Force
```

With PowerShell 7 on macOS or Linux:

```powershell
pwsh -File ./scripts/package.ps1 -Browser Edge
```

The upload file is **`dist/catan-bga-analyzer-edge-v0.2.3.zip`**. It contains
the shared Chromium runtime and service worker, with `manifest.json` at its
root. The packager removes a Chrome `update_url` if one is present. It does
not include Firefox-only manifest settings.

The manifest's name and description are already browser-neutral. Microsoft's
[Chrome porting guide](https://learn.microsoft.com/en-us/microsoft-edge/extensions/developer-guide/port-chrome-extension)
covers API compatibility, update URLs, and local testing.

## 2. Test the exact package in Edge

1. Open `edge://extensions/` and enable **Developer mode**.
2. Choose **Load unpacked** and select `dist/edge-test`, the extracted folder
   containing `manifest.json`.
3. Refresh BGA tabs, then follow the shared
   [reviewer instructions](../reviewer-instructions.md) through both the
   popup and floating-button paths.
4. Confirm the imported board matches, the analytics destination opens, and
   the BGA game stays unchanged. Check a game iframe, missing table ID, and
   a page with no Catan board.
5. Verify the notices appear before Send and no import request occurs before
   that action. Use the extension card's **Reload** control after rebuilding
   and extracting an updated package.

Microsoft documents this workflow in its
[sideloading guide](https://learn.microsoft.com/en-us/microsoft-edge/extensions/getting-started/extension-sideloading).

## 3. Create the Edge listing

Open the [Partner Center developer dashboard](https://partner.microsoft.com/dashboard/microsoftedge/public/login).
Register for the Microsoft Edge developer program if the account is not
already enrolled. In Partner Center this workspace is also available through
**Home → Workspaces → Edge**. Choose **Create new extension**, upload the
Edge ZIP, and resolve any package validation findings.

Complete availability, properties, privacy, and the English store listing
using these materials:

| Field | Content |
| --- | --- |
| Name and summary | The values in the package manifest: Catan BGA Analyzer and its existing board-import description. |
| Detailed description | Reuse the detailed description from [listing-en.md](../listing-en.md); omit its Chrome dashboard instructions. |
| Website | https://catan.soft2u.ro/catan-board-analyzer |
| Support | https://github.com/soft2u/catan-board-analyzer-bga/issues |
| Privacy policy | https://github.com/soft2u/catan-board-analyzer-bga/blob/main/PRIVACY.md |
| Images | Existing [store icon](../assets/store-icon-128.png) and [screenshots](../assets/); inspect the current dashboard's size requirements and previews. |
| Notes for certification | Reuse [reviewer-instructions.md](../reviewer-instructions.md), with tested BGA access and Edge-specific installation context. |

The [privacy declarations](../privacy-declarations.md) document the actual
payload and permission justifications. Match these facts to Edge's current
privacy fields: the extension transmits board content and an optional source
table ID, and the service retains import/IP data. Do not select a declaration
that says no data is collected. All extension executable code is packaged;
the separately opened analysis website is not remote code run by the extension.

Choose the actual publisher/contact details, listing category, markets, and
visibility in the account. Verify the privacy URL displays the intended
notice. Put permitted reviewer login details only in the private certification
notes if BGA access requires them.

After completing the draft and testing the uploaded package, use **Publish**
to submit it for Microsoft certification. A successfully built or uploaded ZIP
does not establish publication. Follow Microsoft's
[publishing guide](https://learn.microsoft.com/en-us/microsoft-edge/extensions/publish/publish-extension)
and [developer registration guide](https://learn.microsoft.com/en-us/microsoft-edge/extensions/publish/create-dev-account)
for the current account and submission workflow.
