# GitHub Setup Guide

How to publish this folder to GitHub and use it from any machine.

---

## 1. Create the repository

### Option A – GitHub website (no git needed)

1. Go to <https://github.com/new>.
2. **Repository name:** `burp-mcp-setup` (or anything you like).
3. **Description:** `Portable Burp Suite MCP Server setup kit (BApp v1.4.1 + OpenCode config + scripts)`.
4. **Visibility:** Public (or Private).
5. Leave *Add a README*, *Add .gitignore* and *Choose a license* **empty** (the folder already has files).
6. Click **Create repository**.
7. On the next page click **uploading an existing file**.
8. Open `%USERPROFILE%\Desktop\mcp` in File Explorer, select **all files inside** it
   (not the `mcp` folder itself), and drag them onto the GitHub page.
9. Wait for `burp-mcp-server-1.4.1.bapp` (30 MB) to finish uploading.
10. Commit message: `Initial commit: Burp MCP Server portable setup kit` → **Commit changes**.

### Option B – Git command line

Open PowerShell in the `mcp` folder and run (replace `YOUR-USERNAME`):

```powershell
cd $env:USERPROFILE\Desktop\mcp
git init
git branch -M main
git add .
git commit -m "Initial commit: Burp MCP Server portable setup kit"
git remote add origin https://github.com/YOUR-USERNAME/burp-mcp-setup.git
git push -u origin main
```

> First push asks you to sign in: either a browser window opens (Git Credential Manager),
> or use a **Personal Access Token** as the password
> (GitHub → Settings → Developer settings → Personal access tokens → Fine-grained tokens → *Contents: Read and write*).

If `git` is not installed: `winget install --id Git.Git -e --source winget`.

---

## 2. What gets published

```
burp-mcp-setup/
├── .gitignore                          # ignores local configs, backups, logs
├── README.md                           # setup + usage + troubleshooting
├── GITHUB-SETUP.md                     # this file
├── burp-mcp-server-1.4.1.bapp          # official PortSwigger MCP Server BApp (30 MB)
├── burp-mcp-server-1.4.1.bapp.sha256   # checksum
├── opencode-burp-mcp.jsonc             # OpenCode config snippet
├── setup.ps1                           # one-shot installer
└── test-mcp.ps1                        # MCP self-test
```

- **No API keys, tokens, passwords or personal paths** are in any of these files.
- `.gitignore` excludes `opencode.jsonc`, `.env*`, `*.bak`, `*.log` — so if you ever copy your
  real OpenCode config (which contains provider keys) into the folder, it won't be committed.
- `burp-mcp-server-1.4.1.bapp` is 30 MB: fine for normal GitHub (100 MB limit per file), no Git LFS.

### Before pushing (optional safety check)

```powershell
git status                    # check the file list
git grep -nE "sk-|thk_|api[_-]?key|password"  # should print nothing
```

---

## 3. Using the repo on another machine

### Easiest – download the ZIP

1. Open the repo page → green **Code** button → **Download ZIP**.
2. Extract to e.g. `C:\Users\<you>\Desktop\mcp`.
3. Open **PowerShell** in that folder and run:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\setup.ps1
   ```

4. Continue with **README → Step 3 (Load the extension in Burp)**.

### Or clone with git

```powershell
git clone https://github.com/YOUR-USERNAME/burp-mcp-setup.git "$env:USERPROFILE\Desktop\mcp"
cd "$env:USERPROFILE\Desktop\mcp"
powershell -ExecutionPolicy Bypass -File .\setup.ps1
```

### After `setup.ps1`

1. Start **Burp Suite** → **Extensions → Installed → Add → Java** →
   `%USERPROFILE%\burp-extensions\burp-mcp-server-1.4.1.bapp` → **Next**.
2. Open the new **MCP** tab → toggle **ON** (listener `http://127.0.0.1:9876`).
3. Verify:

   ```powershell
   opencode mcp list        # ✓ burp  connected
   ```

   or `powershell -ExecutionPolicy Bypass -File .\test-mcp.ps1`
   (expect `tools/list -> 24 tools`, `base64_encode` OK).

> Not using OpenCode? Run `.\setup.ps1 -SkipOpenCode` and point your MCP client
> (Claude Desktop, Cursor, ...) to `http://127.0.0.1:9876/mcp` with **Streamable HTTP** —
> see `opencode-burp-mcp.jsonc` for the shape of the config.

---

## 4. Updating the repo later

```powershell
cd $env:USERPROFILE\Desktop\mcp
git add .
git commit -m "Describe what changed"
git push
```

### Updating the extension to a newer BApp version

1. Download the new `.bapp` (Burp → **BApp Store → MCP Server**, or
   <https://portswigger.net/bappstore>).
2. Replace `burp-mcp-server-1.4.1.bapp` (rename to the new version) and regenerate the checksum:

   ```powershell
   $f = "burp-mcp-server-1.5.0.bapp"
   "$((Get-FileHash $f -Algorithm SHA256).Hash.ToLower())  $f" | Set-Content "$f.sha256" -Encoding ASCII
   ```

3. Update the version number in `README.md`, `setup.ps1` (`$bappName`) and `GITHUB-SETUP.md`.
4. Commit and push.

---

## 5. Optional polish

- **Releases:** GitHub → repo → **Releases** → *Draft a new release* → tag `v1.4.1` →
  attach the `.bapp` as a release asset if you want a direct download link.
- **License:** already included – the scripts/docs are under the **MIT License** (`LICENSE`);
  the BApp itself remains © PortSwigger Ltd. under its own terms.
- **Repo topics:** `burp-suite`, `mcp`, `model-context-protocol`, `opencode`, `bapp`.

---

## 6. Security notes

- **Never commit** your real `%USERPROFILE%\.config\opencode\opencode.jsonc` — it contains
  provider API keys. The `setup.ps1` script edits that file on the local machine only.
- If you ever paste a config snippet into an issue/README, remove `apiKey` lines first.
- The `.bapp` is the **official signed PortSwigger BApp Store package** (UUID
  `9952290f04ed4f628e624d0aa9dccebc`, serial 17); its SHA-256 is
  `a89c0a02dbe0edbf94eb998eb17d628054834d7c7dca3388f35e2af4bcbe16c3`.
- The MCP server binds to `127.0.0.1:9876` only — it is not exposed to the network.

---

## 7. Quick troubleshooting for GitHub

| Problem | Fix |
|---|---|
| `git push` asks for a password and rejects it | GitHub no longer accepts account passwords — use a **Personal Access Token** (see Option B) or sign in via the browser prompt. |
| `remote origin already exists` | `git remote set-url origin https://github.com/YOUR-USERNAME/burp-mcp-setup.git` |
| Upload page says file too large | The `.bapp` is 30 MB (limit 100 MB). If you ever add larger files, use **Releases** assets or Git LFS. |
| `setup.ps1` fails on the new PC: *"running scripts is disabled"* | `powershell -ExecutionPolicy Bypass -File .\setup.ps1` |
| Downloaded ZIP: `.bapp` won't open in Burp | Extract the ZIP first — Burp needs a real file on disk, not a file inside the ZIP preview. |
| OpenCode still says `burp` disconnected after setup | Make sure Burp is running and the **MCP** tab toggle is **ON**, then `opencode mcp list` again. |
