param(
    [string]$Command, # 'run'
    [string]$SystemPrompt, # --system ...
    [string]$UserPrompt
)

# Gestion simplifiée des arguments positionnels si --system n'est pas nommé explicitement par PowerShell
# (Dans le worker, on appelle: gemini-cli run --system "Role" "Task")
# PowerShell passe parfois les arguments différemment selon le parseur.

# On simule un délai de réflexion
Start-Sleep -Seconds 1

# Simulation d'échec pour le "Breaker" ou si le prompt contient "fail"
if ($UserPrompt -match "fail" -or $args -match "fail") {
    # On écrit sur stderr
    $Host.UI.WriteErrorLine("SIMULATED_ERROR: The prompt contains forbidden keywords or the model is overloaded.")
    exit 1
}

# Simulation de réponse standard
if ($UserPrompt -match "fix" -or $args -match "fix") {
    "Fixed Prompt: Write a short poem about Rust programming avoiding the letter 'e'."
}
else {
    "Here is the content you requested based on the prompt: $UserPrompt"
    "---"
    "This is a simulated AI response."
}
