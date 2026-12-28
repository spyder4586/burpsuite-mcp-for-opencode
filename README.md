# Burp Suite MCP Server – portable setup kit

Everything needed to connect **Burp Suite** (Community or Professional) to an AI client
that speaks MCP (OpenCode, Claude Desktop, Cursor, ...) on another Windows machine.

| File | Purpose |
|---|---|
| `burp-mcp-server-1.4.1.bapp` | Official PortSwigger **MCP Server** BApp v1.4.1 (same file Burp's BApp Store installs). Works in Community and Professional. |
| `burp-mcp-server-1.4.1.bapp.sha256` | SHA-256 checksum of the `.bapp` (verified by `setup.ps1`). |
| `setup.ps1` | One-shot setup: copies the extension to `%USERPROFILE%\burp-extensions\` and adds the `mcp.servers.burp` entry to OpenCode's global config (keeps all your other settings, makes a backup). |
| `opencode-burp-mcp.jsonc` | The exact OpenCode config snippet, if you prefer to edit the config by hand. |
| `test-mcp.ps1` | Verifies the MCP server is up: opens a session, lists all 24 tools, calls `base64_encode`. No dependencies besides `curl.exe` (built into Windows 10+). |
| `GITHUB-SETUP.md` | How to publish this folder to GitHub and install it from the repo on another machine. |
| `LICENSE` | MIT license for the scripts and docs in this kit. |
| `.gitignore` | Keeps local configs, backups and logs out of git. |
| `README.md` | This file. |

---

## Requirements on the new system

- **Windows 10/11** (the scripts are PowerShell; the steps work on macOS/Linux too if done manually)
- **Burp Suite** v2025.x+ (tested with **Community Edition v2026.12.4**). The BApp manifest requires
  `MinPlatformVersion: 26` and supports both Pro and Community.
- **OpenCode v2.6.7** (or any MCP client that supports *Streamable HTTP*)
- `curl.exe` (ships with Windows 10 1803+) for `test-mcp.ps1`

---

## Step 1 – Copy the folder

Copy the whole `mcp` folder to the new PC (e.g. to the Desktop). Keep all files together.

## Step 2 – Run `setup.ps1`

Open **PowerShell** in the `mcp` folder and run:

```powershell
powershell -ExecutionPolicy Bypass -File .\setup.ps1
```

What it does:

1. Verifies the `.bapp` SHA-256 and copies it to `%USERPROFILE%\burp-extensions\burp-mcp-server-1.4.1.bapp`
2. Backs up `%USERPROFILE%\.config\opencode\opencode.jsonc` (if it exists) and adds:

   ```jsonc
   "mcp": {
     "servers": {
       "burp": { "type": "remote", "url": "http://127.0.0.1:9876/mcp", "oauth": false }
     }
   }
   ```

   Existing providers / API keys / other MCP servers are preserved.
   (If you don't use OpenCode, skip this with `.\setup.ps1 -SkipOpenCode` and use
   `opencode-burp-mcp.jsonc` as a reference for your client.)

> If PowerShell blocks scripts: `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned` once,
> or run `powershell -ExecutionPolicy Bypass -File .\setup.ps1` as shown above.

## Step 3 – Load the extension in Burp

1. Start **Burp Suite**.
2. Go to **Extensions → Installed** and click **Add**.
3. Extension type **Java**, then **Select file…** and pick:

   `%USERPROFILE%\burp-extensions\burp-mcp-server-1.4.1.bapp`

   (Alternative: **Extensions → BApp Store → MCP Server → Install** downloads the same v1.4.1.)
4. Click **Next**. A new **MCP** tab appears in Burp. Make sure the toggle at the top is **ON**.
   The default listener is `http://127.0.0.1:9876` – that is what the OpenCode config expects.
5. (Recommended) Check the approval options in the MCP tab:
   - ☑ **Require approval for HTTP requests**
   - ☑ **Require approval for project data access**
   - ☐ **Enable tools that can edit your config** (tick only if you want `set_project_options` / `set_user_options`)
   - ☐ **Always allow HTTP history / WebSocket history / Organizer access** (tick to stop per-call prompts)

   The MCP settings persist across restarts once the extension is loaded in the project
   (use **Burp → Project → Save project** or **User settings** to keep it permanently).

## Step 4 – Verify

In a **new** terminal:

```powershell
opencode mcp list          # expect:  ✓ burp  connected
```

or run the bundled self-test (works without OpenCode):

```powershell
powershell -ExecutionPolicy Bypass -File .\test-mcp.ps1
```

Expected: `initialize` OK, `tools/list -> 24 tools`, `base64_encode` OK.

## Step 5 – Use it

Ask OpenCode to call a Burp tool, e.g. *"Use the burp MCP tool get_proxy_http_history to show the last 5 requests."*

- Read-only/utility tools (`base64_*`, `url_*`, `generate_random_string`, `output_*_options`) run without a prompt.
- Tools that read Burp data or send traffic show a small dialog **inside Burp**:
  - *An MCP client is requesting access to your Burp Suite HTTP history / WebSocket history / Organizer items.* → **Allow Once / Always Allow … / Deny**
  - *An MCP client is requesting to send an HTTP request to: …* → **Allow Once / Always Allow Host / Always Allow Host:Port / Deny**
  - *An MCP client is requesting access to your Burp Suite configuration* (config editing)
- You must click the dialog in Burp for the call to finish. Tick the "Always allow …" boxes in the MCP tab to auto-approve.

---

## What you get – 24 MCP tools (Community and Professional)

| Category | Tools |
|---|---|
| Encoding / random | `base64_encode`, `base64_decode`, `url_encode`, `url_decode`, `generate_random_string` |
| HTTP history | `get_proxy_http_history`, `get_proxy_http_history_regex` |
| WebSocket history | `get_proxy_websocket_history`, `get_proxy_websocket_history_regex` |
| Organizer | `get_organizer_items`, `get_organizer_items_regex` |
| Repeater / Intruder | `create_repeater_tab`, `create_repeater_tab_http2`, `send_to_intruder`, `get_active_editor_contents`, `set_active_editor_contents` |
| Send requests | `send_http1_request`, `send_http2_request` |
| Config | `output_project_options`, `output_user_options`, `set_project_options`, `set_user_options` |
| Burp state | `set_proxy_intercept_state`, `set_task_execution_engine_state` |

**Professional-only** (not registered in Community): `generate_collaborator_payload`,
`get_collaborator_interactions`, `get_scanner_issues` and the Collaborator tools – the count
is 24 in Community.

---

## Manual setup (without `setup.ps1`)

1. Copy `burp-mcp-server-1.4.1.bapp` anywhere on disk.
2. Burp → **Extensions → Installed → Add → Java** → select the `.bapp` → **Next** → MCP tab toggle **ON**.
3. OpenCode config `%USERPROFILE%\.config\opencode\opencode.jsonc` – merge in the block from
   `opencode-burp-mcp.jsonc` (do **not** overwrite your existing providers).
4. `opencode mcp list` → `✓ burp  connected`.

Other MCP clients: use the URL `http://127.0.0.1:9876/mcp` with **Streamable HTTP**
transport (no OAuth). The extension also ships a stdio proxy and a Claude Desktop auto-installer
in its **MCP** tab if your client only supports stdio.

---

## Troubleshooting

| Symptom | Fix |
|---|---|
| `opencode mcp list` shows `burp` failed / `no mcp-session-id` | Burp is not running, or the **MCP** tab toggle is OFF, or port 9876 is blocked. Start Burp → MCP tab → toggle ON. |
| `curl: (7) Failed to connect to 127.0.0.1 port 9876` | Same as above. Check `Get-NetTCPConnection -LocalPort 9876` shows Burp's PID. |
| Tools list is empty or fewer than 24 | Extension did not load. Extensions → Installed → check **MCP Server** is listed and has no errors. Re-add the `.bapp`. |
| Tool call hangs forever | A Burp approval dialog is waiting – bring Burp to the front and click **Allow Once** (or enable the "Always allow" options in the MCP tab). |
| `set_project_options` / `set_user_options` say *"User has disabled configuration editing"* | Tick **Enable tools that can edit your config** in the MCP tab. |
| `get_active_editor_contents` returns `<No active editor>` | Click inside a Repeater (or other message editor) request first. |
| Port 9876 already in use | Change the port in the MCP tab **Advanced Options → Server port**, then update the URL in the OpenCode config. |
| Extension loaded but MCP tab missing | Check **Extensions → Installed** for errors; Burp Community needs v2025.x+ (BApp `MinPlatformVersion: 26`). |
| OpenCode config edited by hand and `mcp list` still shows old state | Restart OpenCode (or `opencode service restart` if available) after changing the config. |

## Publishing this folder to GitHub

See **[GITHUB-SETUP.md](GITHUB-SETUP.md)** for the full step-by-step guide (create repo, upload,
clone on another PC, update later). Short version:

- **No credentials are included.** Nothing in this folder contains API keys, tokens, passwords
  or your personal paths (`setup.ps1` uses `$env:USERPROFILE`).
- Your own OpenCode config (with provider keys) is **not** part of this folder – `setup.ps1`
  only adds the `burp` MCP entry to it on each machine.
- `.gitignore` already ignores `.env`, `*.bak`, `opencode.jsonc` and logs so you can't
  accidentally commit a local config.
- `burp-mcp-server-1.4.1.bapp` is 30 MB (well under GitHub's 100 MB per-file limit);
  no Git LFS needed.

## Notes / caveats

- The `.bapp` is a signed BApp Store package (UUID `9952290f04ed4f628e624d0aa9dccebc`, serial 17).
  Its SHA-256 is `a89c0a02dbe0edbf94eb998eb17d628054834d7c7dca3388f35e2af4bcbe16c3`.
- Burp Community's **Temporary project** works fine; the MCP settings (port, approvals) are
  stored in the extension's persisted data and survive as long as Burp's user config does.
- `setup.ps1` never touches Burp's own config files – only the `.bapp` copy and OpenCode's config.
- Tested on: Windows 11, Burp Suite Community **v2026.12.4**, OpenCode **v2.6.7**, MCP Server BApp **v1.4.1**
  (protocol `2025-03-26`, Streamable HTTP).

## License

The scripts and documentation in this kit are released under the **MIT License** – see [LICENSE](LICENSE).
The bundled `burp-mcp-server-1.4.1.bapp` is the official PortSwigger BApp and remains
© PortSwigger Ltd. under its own terms.
