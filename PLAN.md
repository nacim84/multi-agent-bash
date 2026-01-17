# Plan de Développement : Orchestrateur Multi-Agents PowerShell

Ce document détaille les étapes techniques pour implémenter l'orchestrateur d'agents AI avec capacité d'auto-correction, basé sur la stratégie définie dans `IDEA.txt`.

## Phase 1 : Le Worker (Sub-Agent)
**Objectif :** Créer une unité d'exécution autonome capable de lancer une commande `gemini-cli`, de capturer les erreurs et de rapporter un résultat structuré.

*   [ ] **Tâche 1.1 : Définition du ScriptBlock**
    *   Définir un `ScriptBlock` PowerShell qui accepte les paramètres : `$AgentID`, `$SystemRole`, `$TaskPrompt`, `$WorkspacePath`, `$RetryCount`.
*   [ ] **Tâche 1.2 : Gestion des I/O (Entrées/Sorties)**
    *   Définir les chemins de fichiers uniques pour `stdout` et `stderr` basés sur l'ID de l'agent.
*   [ ] **Tâche 1.3 : Exécution de Gemini**
    *   Implémenter l'appel à `gemini-cli run` avec redirection des erreurs vers le fichier de log défini.
*   [ ] **Tâche 1.4 : Gestion d'Erreurs et Retour**
    *   Vérifier si le fichier d'erreur contient des données.
    *   **Succès :** Retourner un `PSCustomObject` avec `Status='SUCCESS'` et le contenu généré.
    *   **Échec :** Retourner un `PSCustomObject` avec `Status='FAILED'`, la cause racine (contenu de stderr), et le prompt original.

## Phase 2 : Le Cerveau (Auto-Correction)
**Objectif :** Créer une fonction capable d'analyser une erreur et de reformuler le prompt pour corriger le problème.

*   [ ] **Tâche 2.1 : Fonction `Get-CorrectedPrompt`**
    *   Créer la fonction acceptant `$OriginalPrompt` et `$ErrorCause`.
*   [ ] **Tâche 2.2 : Construction du Meta-Prompt**
    *   Construire une instruction pour Gemini : *"You are a prompt engineer. A sub-agent failed with error: [Error]. Fix this prompt..."*.
*   [ ] **Tâche 2.3 : Appel Synchrone**
    *   Appeler `gemini-cli` directement (pas en job) pour obtenir la correction immédiatement.
    *   Nettoyer la sortie pour ne récupérer que le nouveau prompt.

## Phase 3 : L'Orchestrateur (Main Loop)
**Objectif :** Gérer le cycle de vie des agents, surveiller les jobs et déclencher l'auto-correction si nécessaire.

*   [ ] **Tâche 3.1 : Initialisation**
    *   Définir la liste des tâches (Agents) et la configuration globale (`$MaxRetries`).
*   [ ] **Tâche 3.2 : Lancement Initial**
    *   Boucle pour démarrer les jobs initiaux avec `Start-Job` en utilisant le `ScriptBlock` de la Phase 1.
*   [ ] **Tâche 3.3 : Boucle de Monitoring**
    *   Utiliser `Receive-Job` et `Wait-Job` (ou polling) pour vérifier l'état des jobs.
*   [ ] **Tâche 3.4 : Logique de Réussite**
    *   Affichage en Vert des résultats réussis.
*   [ ] **Tâche 3.5 : Logique d'Échec et Retry**
    *   Si `Status == 'FAILED'` et `RetryCount < MaxRetries` :
        1. Appeler `Get-CorrectedPrompt` (Phase 2).
        2. Relancer un nouveau `Start-Job` avec le prompt corrigé et `RetryCount + 1`.
        3. Logger la tentative en Cyan.
    *   Si `MaxRetries` atteint : Logger l'échec définitif en Rouge.
*   [ ] **Tâche 3.6 : Nettoyage**
    *   Supprimer les jobs terminés et les fichiers temporaires.

## Phase 4 : Validation et Robustesse
*   [ ] **Tâche 4.1 : Test des Arguments**
    *   Vérifier que les variables (strings avec espaces) passent correctement dans `Start-Job` (problème fréquent PowerShell).
*   [ ] **Tâche 4.2 : Test End-to-End**
    *   Lancer le script avec une tâche conçue pour échouer (ex: demande de fichier inexistant) et vérifier que l'auto-correction s'active.
