# Multi-Agent PowerShell Orchestrator

Ce projet implémente un système multi-agents auto-correcteur utilisant PowerShell et `gemini-cli`. Il est basé sur une stratégie de "Step-by-Step Prompting" pour générer un code complexe et fonctionnel.

## 🎯 Objectif

L'objectif est de démontrer comment orchestrer des sous-agents (jobs en arrière-plan) qui exécutent des tâches via un LLM (`gemini-cli`). Si un agent échoue, le système analyse l'erreur et demande à l'IA de corriger son propre prompt avant de relancer la tâche (Self-Correction).

## 🏗 Architecture

Le système est construit en trois composants principaux :

1.  **Le Worker (Sub-Agent)** : Un `ScriptBlock` PowerShell qui s'exécute en arrière-plan. Il lance `gemini-cli`, capture les sorties (stdout/stderr) et renvoie un objet structuré (`PSCustomObject`) indiquant le succès ou l'échec avec la cause racine.
2.  **Le Cerveau (Self-Correction)** : La fonction `Get-CorrectedPrompt`. En cas d'échec d'un worker, elle prend le prompt original et l'erreur, et demande à l'IA de générer un prompt corrigé.
3.  **L'Orchestrateur** : La boucle principale qui lance les jobs, surveille leur état, et gère la logique de réessai (Retry Loop) en utilisant le mécanisme d'auto-correction jusqu'à un nombre maximum de tentatives.

## 🚀 Reproduction (Step-by-Step Prompting)

Pour générer ce code via une IA, suivez ces 3 étapes (Prompts) :

### Étape 1 : Le Worker
Créez le bloc de code qui s'exécute en background. Il doit accepter des paramètres (`$AgentID`, `$SystemRole`, etc.), rediriger `stderr` pour capturer les erreurs, et retourner un objet avec le statut.

### Étape 2 : L'Auto-Correction
Générez la fonction qui agit comme le "Cerveau". Elle prend en entrée le prompt échoué et l'erreur, et retourne une version corrigée par l'IA.

### Étape 3 : L'Orchestrateur
Assemblez le tout dans une boucle principale. Elle gère la liste des tâches, lance les `Start-Job`, surveille les résultats avec `Receive-Job`, et déclenche la logique de réparation si un job échoue (`Status == 'FAILED'`).

## 🛠 Prérequis

*   PowerShell (Core ou Windows PowerShell)
*   `gemini-cli` installé et accessible dans le PATH.
