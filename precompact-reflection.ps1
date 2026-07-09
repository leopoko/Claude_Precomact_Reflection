# PreCompact hook: before compaction, resume this session with "claude -p"
# and let it write session reflections to the project.
#
# The prompt text lives in reflection-prompt.md (same folder).
# Edit that file freely - no programming knowledge needed.
#
# NOTE: keep this .ps1 ASCII-only (PowerShell 5.1 misreads BOM-less UTF-8).

$ErrorActionPreference = 'Continue'

# Prevent infinite recursion: the spawned claude process inherits this env
# var, so if IT ever triggers PreCompact, this hook exits immediately.
if ($env:REFLECTION_HOOK_ACTIVE -eq '1') { exit 0 }
$env:REFLECTION_HOOK_ACTIVE = '1'

$logFile = Join-Path $PSScriptRoot 'precompact-reflection.log'

try {
    # Hook input arrives as JSON on stdin.
    $hookInput = [Console]::In.ReadToEnd() | ConvertFrom-Json
    $sessionId = $hookInput.session_id
    if ($hookInput.cwd) { Set-Location $hookInput.cwd }

    "[{0}] start session={1} trigger={2}" -f (Get-Date -Format s), $sessionId, $hookInput.trigger |
        Add-Content $logFile

    $promptFile = Join-Path $PSScriptRoot 'reflection-prompt.md'
    $prompt = Get-Content $promptFile -Raw -Encoding UTF8
    # Strip a UTF-8 BOM if the editor saved one (invisible char confuses claude).
    $prompt = $prompt.TrimStart([char]0xFEFF)

    # Send the prompt to claude via stdin as UTF-8 so Japanese text survives.
    $OutputEncoding = New-Object System.Text.UTF8Encoding($false)
    try { [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false) } catch {}

    # --resume + --fork-session: re-opens this session's full history in a
    # separate one-shot session (the original session file is not touched).
    # Because this runs right after an API call, the Anthropic prompt cache
    # (5 min TTL) is still warm, so the huge context is mostly cache hits.
    # --permission-mode acceptEdits lets it create the reflection file
    # inside the project without permission prompts.
    $result = $prompt | claude -p --resume $sessionId --fork-session --permission-mode acceptEdits
    "[{0}] claude exit={1}" -f (Get-Date -Format s), $LASTEXITCODE | Add-Content $logFile
    if ($result) { $result | Out-String | Add-Content $logFile -Encoding UTF8 }
} catch {
    "[{0}] error: {1}" -f (Get-Date -Format s), $_ | Add-Content $logFile
}

# Always exit 0 so compaction itself is never blocked by this hook.
exit 0
