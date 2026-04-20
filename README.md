# Clean IDE

A fork of VS Code (1.95.3) with all built-in AI features stripped: Chat, Inline Chat, Inline Completions (AI ghost-text), and Interactive Notebook AI scaffolding.

## What this repo contains

This is a **patch repo**, not a full source tree. It carries:

- `0001-strip-ai-features.patch` — the surgical diff against `microsoft/vscode@1.95.3`. Three files touched: two workbench import boundaries and `product.json` for rebrand.
- `install-extensions.bat` — Windows helper to install per-extension npm deps without invoking native module builds (`--ignore-scripts`).
- `build-macos.sh` — macOS build script that produces a `.dmg` installer.
- `.github/workflows/build-macos.yml` — GitHub Actions workflow that builds the `.dmg` on a macOS runner. Push to `main`, grab the artifact.

## Design notes

The removal follows Open/Closed: instead of deleting `src/vs/workbench/contrib/chat/`, `inlineChat/`, `interactive/`, `inlineCompletions/`, we cut the imports at the workbench entry point. The contrib code stays on disk but is dead — no contribution is registered, no UI surface, no menu entries, no keybindings, no telemetry. This avoids cascading breakage from internal references and makes upstream rebases trivial (only re-resolve the entry-point file).

No code in `src/vs/workbench/contrib/*` outside the four removed dirs imports them, so the cut is clean.

## Setup (any platform)

```bash
git clone --depth 1 --branch 1.95.3 https://github.com/microsoft/vscode.git clean-ide
cd clean-ide
git apply ../0001-strip-ai-features.patch
```

## Build & run for development (web, no native compile)

Works on Windows/macOS/Linux without a C++ toolchain. Useful for iterating on the fork.

```bash
# 1. Root deps (skip native modules — we don't need them for the web build)
npm install --ignore-scripts

# 2. Build subdir deps
cd build && npm install --ignore-scripts && cd ..

# 3. Per-extension deps
#   On Windows: run install-extensions.bat from cmd.exe (NOT git-bash — npm.cmd spawn fails)
#   On macOS/Linux: use the equivalent loop below
for d in $(node -e "console.log(require('./build/npm/dirs').dirs.filter(d => d.startsWith('extensions')).join(' '))"); do
  (cd "$d" && npm install --ignore-scripts --no-audit --no-fund)
done

# 4. Compile core + extensions for web
npm run compile-web

# 5. Watch for changes (extensions hot-rebuild)
npm run watch-web &

# 6. Serve the IDE in a browser
./scripts/code-web.sh --port 9888
# → http://localhost:9888
```

## Build the desktop app (macOS .dmg)

Run on a Mac. Requires Xcode command-line tools (`xcode-select --install`).

```bash
./build-macos.sh
# Output: dist/Clean-IDE-1.95.3.dmg
```

Or push to GitHub and let the workflow build it: see `.github/workflows/build-macos.yml`.

## Build the desktop app (Windows .exe)

Requires the **Desktop development with C++** workload from Visual Studio 2022 Build Tools (≈5GB):

```powershell
winget install Microsoft.VisualStudio.2022.BuildTools --override "--quiet --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended"
```

Then a normal `npm install` (no `--ignore-scripts`) followed by `npm run compile && npm run electron`. See VS Code's [How to Contribute](https://github.com/microsoft/vscode/wiki/How-to-Contribute) doc for the full Windows build dance.

## Gotchas observed during the initial build

- **`npm install` fails on Windows without MSVC C++ workload.** Native modules (`@vscode/windows-mutex`, `node-pty`, `@vscode/spdlog`, etc.) need MSBuild. Use `--ignore-scripts` when only targeting web.
- **`postinstall.js` aborts on the first failed extension.** Sequential loop; one MSVC failure in `remote/` kills all subsequent extension installs. Use `install-extensions.bat` instead, which skips `remote/` and continues past failures.
- **Don't run `npm.cmd`-spawning scripts from git-bash on Windows.** `cp.spawnSync` can't find `cmd.exe` from a git-bash subshell environment. Use native `cmd.exe`.
- **The browser shows blank until `compile-web` finishes.** `watch-web` only handles extensions; the core workbench needs a one-shot `npm run compile-web` first. After that, the watch keeps it fresh.

## Going further

Possible next removals (all live in `src/vs/workbench/`):

- `api/common/extHostChatAgents2.ts`, `extHostChatVariables.ts`, `extHostLanguageModels.ts`, `extHostLanguageModelTools.ts` — the extension-API surface for AI. Removing these requires also pruning their wiring in `extHost.api.impl.ts`. Not strictly necessary if no extension instantiates them, but tightens the fork.
- `contrib/speech/` — currently kept (used by accessibility dictation, not just chat voice input). Audit if you want to remove it too.
- Telemetry: see `platform/telemetry/`. Disable via `product.json` `aiConfig` and related fields, or strip the contrib entirely.

## License

VS Code is MIT (Microsoft). This patch is MIT.
