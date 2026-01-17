# Chargement des dépendances
. "$PSScriptRoot\step1_worker.ps1"
. "$PSScriptRoot\step2_brain.ps1"

# Configuration Globale
$MaxRetries = 3
$WorkspacePath = $PSScriptRoot
$Jobs = @()

# Définition des Tâches (Agents)
$Tasks = @(
    @{ AgentID = "Agent_Coder";    Role = "Python Developer"; Task = "Write a Python script to print 'Hello World'" },
    @{ AgentID = "Agent_Writer";   Role = "Tech Writer";      Task = "Write a short poem about Rust programming" },
    @{ AgentID = "Agent_Breaker";  Role = "Tester";           Task = "This prompt is designed to fail" } # Test case for error handling
)

# Fonction helper pour lancer un job
function Start-AgentJob {
    param($TaskObj, $CurrentPrompt, $RetryCount)

    Write-Host "[$($TaskObj.AgentID)] Starting Job (Retry: $RetryCount)..." -ForegroundColor Gray

    # Note: On passe les arguments strictement dans l'ordre attendu par le param() du ScriptBlock
    $Job = Start-Job -ScriptBlock $SubAgentBlock -ArgumentList @(
        $TaskObj.AgentID,
        $TaskObj.Role,
        $CurrentPrompt,
        $WorkspacePath,
        $RetryCount
    )
    
    # On attache l'objet Task au Job pour garder le contexte
    $Job | Add-Member -MemberType NoteProperty -Name "TaskData" -Value $TaskObj
    $Job | Add-Member -MemberType NoteProperty -Name "CurrentPrompt" -Value $CurrentPrompt
    return $Job
}

# 1. Lancement Initial
Write-Host "=== Starting Orchestrator ===" -ForegroundColor Magenta
foreach ($Task in $Tasks) {
    $Jobs += Start-AgentJob -TaskObj $Task -CurrentPrompt $Task.Task -RetryCount 0
}

# 2. Boucle de Monitoring
while (($Jobs | Where-Object { $_.State -eq 'Running' }).Count -gt 0) {
    Start-Sleep -Seconds 2
    
    # On récupère les jobs terminés qui ont encore des données ("HasMoreData" est souvent true tant qu'on a pas Receive-Job)
    # Mais ici on filtre sur State Completed ou Failed pour traiter le résultat
    $CompletedJobs = $Jobs | Where-Object { $_.State -eq 'Completed' -or $_.State -eq 'Failed' }
    
    foreach ($Job in $CompletedJobs) {
        # On récupère le résultat (PSCustomObject)
        # -Keep permet de garder les données si on veut debugger, mais ici on consomme
        $Results = Receive-Job -Job $Job
        
        # S'il n'y a pas de résultat structuré (ex: crash script pur), on gère manuellement
        if (-not $Results) {
            Write-Host "[$($Job.TaskData.AgentID)] CRITICAL ERROR: Job crashed without output." -ForegroundColor Red
            Remove-Job -Job $Job
            continue
        }

        foreach ($Res in $Results) {
            if ($Res.Status -eq 'SUCCESS') {
                Write-Host "[$($Res.AgentID)] SUCCESS!" -ForegroundColor Green
                Write-Host "OUTPUT: $($Res.Result)" -ForegroundColor DarkGreen
            }
            elseif ($Res.Status -eq 'FAILED') {
                Write-Host "[$($Res.AgentID)] FAILED (Retry $($Res.RetryCount)/$MaxRetries)" -ForegroundColor Red
                Write-Host "CAUSE: $($Res.RootCause)" -ForegroundColor DarkRed

                if ($Res.RetryCount -lt $MaxRetries) {
                    Write-Host "[$($Res.AgentID)] Attempting Self-Correction..." -ForegroundColor Cyan
                    
                    # APPEL AU CERVEAU (Step 2)
                    $FixedPrompt = Get-CorrectedPrompt -OriginalPrompt $Res.OriginalPrompt -ErrorCause $Res.RootCause
                    
                    Write-Host "[$($Res.AgentID)] New Prompt: $FixedPrompt" -ForegroundColor Cyan
                    
                    # RELANCE (Step 3 - Retry Logic)
                    $NewJob = Start-AgentJob -TaskObj $Job.TaskData -CurrentPrompt $FixedPrompt -RetryCount ($Res.RetryCount + 1)
                    $Jobs += $NewJob
                }
                else {
                    Write-Host "[$($Res.AgentID)] MAX RETRIES REACHED. ABORTING." -ForegroundColor Red
                }
            }
        }
        
        # Nettoyage du job traité de la liste de surveillance active
        # (En réalité on le retire de la liste $Jobs pour ne pas le re-traiter)
        $Jobs = $Jobs | Where-Object { $_.InstanceId -ne $Job.InstanceId }
        Remove-Job -Job $Job
    }
}

Write-Host "=== All Jobs Completed ===" -ForegroundColor Magenta
