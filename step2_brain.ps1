function Get-CorrectedPrompt {
    param(
        [string]$OriginalPrompt,
        [string]$ErrorCause
    )

    $MetaPrompt = "You are a prompt engineer. A sub-agent failed with error: ""$ErrorCause"". Fix this prompt: ""$OriginalPrompt"". Return ONLY the fixed prompt text, nothing else."

    try {
        # Appel synchrone à gemini pour obtenir la correction
        $CorrectedPrompt = gemini "$MetaPrompt"

        if ([string]::IsNullOrWhiteSpace($CorrectedPrompt)) {
            Write-Warning "Gemini returned an empty correction. Using original prompt."
            return $OriginalPrompt
        }

        return $CorrectedPrompt.Trim()
    }
    catch {
        Write-Error "Failed to get corrected prompt: $_"
        return $OriginalPrompt # Fallback sur l'original si la correction échoue
    }
}
