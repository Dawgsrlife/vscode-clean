@echo off
REM Install deps for extensions only — skip remote (needs MSVC).
setlocal enabledelayedexpansion
set ROOT=%~dp0
cd /d "%ROOT%"

set DIRS=extensions extensions\configuration-editing extensions\css-language-features extensions\css-language-features\server extensions\debug-auto-launch extensions\debug-server-ready extensions\emmet extensions\extension-editing extensions\git extensions\git-base extensions\github extensions\github-authentication extensions\grunt extensions\gulp extensions\html-language-features extensions\html-language-features\server extensions\ipynb extensions\jake extensions\json-language-features extensions\json-language-features\server extensions\markdown-language-features extensions\markdown-math extensions\media-preview extensions\merge-conflict extensions\microsoft-authentication extensions\notebook-renderers extensions\npm extensions\php-language-features extensions\references-view extensions\search-result extensions\simple-browser extensions\tunnel-forwarding extensions\typescript-language-features extensions\vscode-api-tests extensions\vscode-colorize-tests

for %%D in (%DIRS%) do (
	echo === Installing in %%D ===
	pushd "%ROOT%%%D"
	call npm install --ignore-scripts --no-audit --no-fund --loglevel=error
	popd
)
echo === DONE ===
