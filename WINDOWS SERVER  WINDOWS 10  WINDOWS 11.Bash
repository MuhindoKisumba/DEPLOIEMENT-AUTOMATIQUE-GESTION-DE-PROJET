<#
###############################################################################
#               DEPLOIEMENT AUTOMATIQUE GESTION DE PROJET
#               WINDOWS SERVER / WINDOWS 10 / WINDOWS 11
#               VERSION PROFESSIONNELLE POWERSHELL
#
# Auteur      : Administration Système
# Description : Déploiement complet de l'environnement :
#               - Docker Desktop
#               - PostgreSQL
#               - PgAdmin
#               - API Python
#               - Grafana
#               - Sauvegarde PostgreSQL
#               - Monitoring
#               - Journalisation
#
# Exécution :
# PowerShell Administrateur
#
# powershell -ExecutionPolicy Bypass -File deploy.ps1
###############################################################################
#>

###############################################################################
# CONFIGURATION GENERALE
###############################################################################

$ProjectName      = "GestionProjet"
$ProjectRoot      = "C:\GestionProjet"

$DatabaseName     = "gestion_projet"
$DatabaseUser     = "admin"
$DatabasePassword = "admin123"

$DockerCompose    = "$ProjectRoot\docker-compose.yml"

$LogFolder        = "$ProjectRoot\Logs"
$BackupFolder     = "$ProjectRoot\Backups"

$Date             = Get-Date -Format "yyyyMMdd_HHmmss"
$LogFile          = "$LogFolder\deployment_$Date.log"

###############################################################################
# FONCTION DE JOURNALISATION
###############################################################################

function Write-Log {

    param(
        [string]$Message,
        [string]$Level = "INFO"
    )

    $Timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"

    $Entry = "[$Timestamp] [$Level] $Message"

    Write-Host $Entry

    Add-Content `
        -Path $LogFile `
        -Value $Entry
}

###############################################################################
# CREATION DES DOSSIERS
###############################################################################

function Initialize-Directories {

    Write-Log "Création de l'arborescence du projet..."

    $Folders = @(
        $ProjectRoot,
        "$ProjectRoot\Database",
        "$ProjectRoot\Api",
        "$ProjectRoot\Grafana",
        "$ProjectRoot\Logs",
        "$ProjectRoot\Backups"
    )

    foreach ($Folder in $Folders) {

        if (-not(Test-Path $Folder)) {

            New-Item `
                -ItemType Directory `
                -Path $Folder `
                -Force | Out-Null

            Write-Log "Créé : $Folder"
        }
    }
}

###############################################################################
# VERIFICATION DE DOCKER
###############################################################################

function Test-Docker {

    Write-Log "Vérification de Docker..."

    try {

        docker version | Out-Null

        Write-Log "Docker opérationnel."

        return $true
    }
    catch {

        Write-Log "Docker non détecté." "ERROR"

        return $false
    }
}

###############################################################################
# DEMARRAGE DE L'INFRASTRUCTURE
###############################################################################

function Start-Infrastructure {

    Write-Log "Démarrage de l'infrastructure Docker..."

    Set-Location $ProjectRoot

    docker compose up -d

    if ($LASTEXITCODE -eq 0) {

        Write-Log "Infrastructure démarrée."
    }
    else {

        Write-Log "Erreur lors du démarrage." "ERROR"
    }
}

###############################################################################
# ARRET DE L'INFRASTRUCTURE
###############################################################################

function Stop-Infrastructure {

    Write-Log "Arrêt de l'infrastructure..."

    Set-Location $ProjectRoot

    docker compose down

    Write-Log "Infrastructure arrêtée."
}

###############################################################################
# ETAT DES CONTENEURS
###############################################################################

function Get-InfrastructureStatus {

    Write-Log "Etat des conteneurs..."

    docker ps -a
}

###############################################################################
# SAUVEGARDE POSTGRESQL
###############################################################################

function Backup-PostgreSQL {

    Write-Log "Début sauvegarde PostgreSQL..."

    $BackupFile = "$BackupFolder\$DatabaseName`_$Date.sql"

    docker exec `
        postgres_gestion_projet `
        pg_dump `
        -U $DatabaseUser `
        $DatabaseName `
        > $BackupFile

    if (Test-Path $BackupFile) {

        Write-Log "Sauvegarde créée : $BackupFile"
    }
    else {

        Write-Log "Echec sauvegarde." "ERROR"
    }
}

###############################################################################
# RESTAURATION POSTGRESQL
###############################################################################

function Restore-PostgreSQL {

    param(
        [string]$BackupFile
    )

    if (-not(Test-Path $BackupFile)) {

        Write-Log "Fichier introuvable : $BackupFile" "ERROR"
        return
    }

    Write-Log "Restauration PostgreSQL..."

    Get-Content $BackupFile |
    docker exec `
        -i `
        postgres_gestion_projet `
        psql `
        -U $DatabaseUser `
        -d $DatabaseName

    Write-Log "Restauration terminée."
}

###############################################################################
# TEST DE CONNECTIVITE POSTGRESQL
###############################################################################

function Test-DatabaseConnection {

    Write-Log "Test de connexion PostgreSQL..."

    docker exec `
        postgres_gestion_projet `
        psql `
        -U $DatabaseUser `
        -d $DatabaseName `
        -c "SELECT version();"

    if ($LASTEXITCODE -eq 0) {

        Write-Log "Connexion PostgreSQL valide."
    }
    else {

        Write-Log "Connexion PostgreSQL échouée." "ERROR"
    }
}

###############################################################################
# TEST DE SANTE DES CONTENEURS
###############################################################################

function Test-ContainersHealth {

    Write-Log "Vérification des conteneurs..."

    docker ps `
    --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
}

###############################################################################
# SURVEILLANCE TEMPS REEL
###############################################################################

function Watch-Containers {

    Write-Log "Surveillance des conteneurs..."

    docker stats
}

###############################################################################
# NETTOYAGE DOCKER
###############################################################################

function Clear-DockerEnvironment {

    Write-Log "Nettoyage Docker..."

    docker system prune -af

    Write-Log "Nettoyage terminé."
}

###############################################################################
# AFFICHAGE DES URLS
###############################################################################

function Show-Services {

    Write-Host ""
    Write-Host "==============================================="
    Write-Host "SERVICES DISPONIBLES"
    Write-Host "==============================================="
    Write-Host ""
    Write-Host "PgAdmin    : http://localhost:8080"
    Write-Host "Grafana    : http://localhost:3000"
    Write-Host "API Python : http://localhost:8000"
    Write-Host "PostgreSQL : localhost:5432"
    Write-Host ""
    Write-Host "Utilisateur PostgreSQL : $DatabaseUser"
    Write-Host "Base PostgreSQL        : $DatabaseName"
    Write-Host ""
}

###############################################################################
# EXECUTION PRINCIPALE
###############################################################################

Clear-Host

Write-Host ""
Write-Host "========================================================="
Write-Host "        DEPLOIEMENT GESTION DE PROJET"
Write-Host "========================================================="
Write-Host ""

Initialize-Directories

if (Test-Docker) {

    Start-Infrastructure

    Start-Sleep -Seconds 15

    Test-DatabaseConnection

    Get-InfrastructureStatus

    Test-ContainersHealth

    Show-Services
}
else {

    Write-Log "Installation interrompue." "ERROR"
}

###############################################################################
# COMMANDES DISPONIBLES
#
# Start-Infrastructure
# Stop-Infrastructure
# Backup-PostgreSQL
# Restore-PostgreSQL "C:\Backups\fichier.sql"
# Get-InfrastructureStatus
# Test-DatabaseConnection
# Watch-Containers
# Clear-DockerEnvironment
###############################################################################