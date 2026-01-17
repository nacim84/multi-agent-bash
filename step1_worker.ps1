$SubAgentBlock = {
    param($AgentID, $SystemRole, $TaskPrompt, $WorkspacePath, $RetryCount)

    $OutputDir = Join-Path $WorkspacePath "logs"
    if (-not (Test-Path $OutputDir)) { New-Item -ItemType Directory -Path $OutputDir | Out-Null }

    $StdOutFile = Join-Path $OutputDir "$($AgentID)_retry$($RetryCount)_out.txt"
    $StdErrFile = Join-Path $OutputDir "$($AgentID)_retry$($RetryCount)_err.txt"

    try {
        # Exécution de gemini
        # On concatène le rôle et le prompt car cette version de CLI ne supporte pas --system
        $CombinedPrompt = "Role: $SystemRole. Task: $TaskPrompt"
        gemini "$CombinedPrompt" > "$StdOutFile" 2> "$StdErrFile"

        $ErrorContent = Get-Content -Path $StdErrFile -Raw
        if (-not [string]::IsNullOrWhiteSpace($ErrorContent)) {
            throw $ErrorContent
        }

        $Result = Get-Content -Path $StdOutFile -Raw
        return [PSCustomObject]@{
            AgentID    = $AgentID
            Status     = 'SUCCESS'
            Result     = $Result
            RetryCount = $RetryCount
        }
    }
    catch {
        return [PSCustomObject]@{
            AgentID        = $AgentID
            Status         = 'FAILED'
            RootCause      = $_.Exception.Message
            OriginalPrompt = $TaskPrompt
            RetryCount     = $RetryCount
        }
    }
}
