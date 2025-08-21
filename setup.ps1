# DevEnvironmentSetup.ps1
# Run this script as Administrator

param(
    [switch]$Force
)

# Function to refresh environment variables
function Refresh-Environment {
    Write-Host "Refreshing environment variables..." -ForegroundColor Yellow
    
    # Try to import Chocolatey profile if it exists
    if (Test-Path "$env:ChocolateyInstall\helpers\chocolateyProfile.psm1") {
        Import-Module "$env:ChocolateyInstall\helpers\chocolateyProfile.psm1"
        Update-SessionEnvironment
    }
    
    # Manual environment refresh
    $env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User")
    
    Write-Host "Environment refreshed." -ForegroundColor Green
}

# Function to check if running as administrator
function Test-Administrator {
    $currentUser = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($currentUser)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

# Main script
Write-Host "=== Development Environment Setup Script ===" -ForegroundColor Cyan

# Check if running as administrator
if (-not (Test-Administrator)) {
    Write-Error "This script must be run as Administrator. Please restart PowerShell as Administrator and run again."
    exit 1
}

try {
    # Step 1: Install Chocolatey
    Write-Host "`nStep 1: Installing Chocolatey..." -ForegroundColor Yellow
    
    if (Get-Command choco -ErrorAction SilentlyContinue) {
        Write-Host "Chocolatey is already installed." -ForegroundColor Green
    } else {
        Write-Host "Installing Chocolatey..."
        Set-ExecutionPolicy Bypass -Scope Process -Force
        [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072
        iex ((New-Object System.Net.WebClient).DownloadString('https://community.chocolatey.org/install.ps1'))
        
        if ($LASTEXITCODE -ne 0) {
            throw "Failed to install Chocolatey"
        }
        
        Write-Host "Chocolatey installed successfully." -ForegroundColor Green
    }
    
    # Refresh environment after Chocolatey installation
    Refresh-Environment
    
    # Step 2: Install Visual Studio 2022 Community
    Write-Host "`nStep 2: Installing Visual Studio 2022 Community..." -ForegroundColor Yellow
    
    if (Get-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*" | Where-Object {$_.DisplayName -like "*Visual Studio*2022*Community*"}) {
        Write-Host "Visual Studio 2022 Community is already installed." -ForegroundColor Green
    } else {
        Write-Host "Installing Visual Studio 2022 Community..."
        choco install visualstudio2022community -y
        
        if ($LASTEXITCODE -ne 0) {
            Write-Warning "Failed to install Visual Studio 2022 Community, but continuing..."
        } else {
            Write-Host "Visual Studio 2022 Community installed successfully." -ForegroundColor Green
        }
    }
    
    Refresh-Environment
    
    # Step 3: Check and install Python
    Write-Host "`nStep 3: Checking Python installation..." -ForegroundColor Yellow
    
    if (Get-Command python -ErrorAction SilentlyContinue) {
        $pythonVersion = python --version 2>&1
        Write-Host "Python is already installed: $pythonVersion" -ForegroundColor Green
    } else {
        Write-Host "Installing Python..."
        choco install python -y
        
        if ($LASTEXITCODE -ne 0) {
            throw "Failed to install Python"
        }
        
        Write-Host "Python installed successfully." -ForegroundColor Green
    }
    
    Refresh-Environment
    
    # Step 4: Handle Node.js and install NVM
    Write-Host "`nStep 4: Handling Node.js and installing NVM..." -ForegroundColor Yellow
    
    # Check if Node.js is installed
    if (Get-Command node -ErrorAction SilentlyContinue) {
        Write-Host "Node.js found. Uninstalling existing Node.js installation..."
        
        # Try to uninstall Node.js via Chocolatey first
        choco uninstall nodejs -y 2>$null
        choco uninstall nodejs.install -y 2>$null
        
        # Additional cleanup for manual Node.js installations
        $nodeInstalled = Get-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*" | Where-Object {$_.DisplayName -like "*Node.js*"}
        if ($nodeInstalled) {
            Write-Host "Manual Node.js installation detected. Please uninstall it manually from Control Panel." -ForegroundColor Yellow
        }
    }
    
    # Install NVM for Windows
    Write-Host "Installing NVM for Windows..."
    choco install nvm -y
    
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to install NVM"
    }
    
    Write-Host "NVM installed successfully." -ForegroundColor Green
    Refresh-Environment
    
    # Step 5: Install and use Node.js 20 via NVM
    Write-Host "`nStep 5: Installing Node.js 20 via NVM..." -ForegroundColor Yellow
    
    # Check if nvm command is available
    if (-not (Get-Command nvm -ErrorAction SilentlyContinue)) {
        Write-Host "NVM not found in PATH. Please close and reopen PowerShell, then run the following commands manually:" -ForegroundColor Yellow
        Write-Host "nvm install 20" -ForegroundColor Cyan
        Write-Host "nvm use 20" -ForegroundColor Cyan
    } else {
        Write-Host "Installing Node.js version 20..."
        & nvm install 20
        
        Write-Host "Setting Node.js version 20 as current..."
        & nvm use 20
        
        Write-Host "Node.js 20 installed and activated via NVM." -ForegroundColor Green
    }
    
    # Final environment refresh
    Refresh-Environment
    
    # Display final status
    Write-Host "`n=== Installation Summary ===" -ForegroundColor Cyan
    Write-Host "Chocolatey: " -NoNewline
    if (Get-Command choco -ErrorAction SilentlyContinue) { Write-Host "✓ Installed" -ForegroundColor Green } else { Write-Host "✗ Failed" -ForegroundColor Red }
    
    Write-Host "Python: " -NoNewline
    if (Get-Command python -ErrorAction SilentlyContinue) { 
        $pythonVer = python --version 2>&1
        Write-Host "✓ $pythonVer" -ForegroundColor Green 
    } else { 
        Write-Host "✗ Not found" -ForegroundColor Red 
    }
    
    Write-Host "NVM: " -NoNewline
    if (Get-Command nvm -ErrorAction SilentlyContinue) { Write-Host "✓ Installed" -ForegroundColor Green } else { Write-Host "✗ Failed" -ForegroundColor Red }
    
    Write-Host "Node.js: " -NoNewline
    if (Get-Command node -ErrorAction SilentlyContinue) { 
        $nodeVer = node --version 2>&1
        Write-Host "✓ $nodeVer" -ForegroundColor Green 
    } else { 
        Write-Host "✗ Not found" -ForegroundColor Red 
    }
    
    Write-Host "`nSetup completed! You may need to restart PowerShell for all changes to take effect." -ForegroundColor Green
    
} catch {
    Write-Error "An error occurred: $($_.Exception.Message)"
    Write-Host "Setup incomplete. Please check the errors above and run again." -ForegroundColor Red
    exit 1
}

Write-Host "`nPress any key to exit..."
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
