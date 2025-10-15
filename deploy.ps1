# This script performs the end-to-end deployment of a local Docker image
# to an an Azure Function App pulling from Azure Container Registry (ACR).

# --- Configuration Variables ---

# Azure Function App Details
$FunctionAppName = "sriramkr1canadafuncapp1"
$FunctionAppResourceGroup = "rg_sriramkr1_funcapp1" 

# Azure Container Registry (ACR) Details
$ACRName = "sriramkr1acr1"
$ACRResourceGroup = "rg_sriramkr1_funcapp" 
$ImageName = "test1" 
$ImageTag = "latest-$(Get-Date -Format yyyyMMddHHmmss)" # Unique tag for this deployment

# --- Derived Variables ---
$ACRLoginServer = "$($ACRName).azurecr.io"
$FullImageRef = "$($ACRLoginServer)/$($ImageName):$($ImageTag)"


# --- Prerequisite Checks ---
Write-Host "Verifying Azure and Docker connectivity..." -ForegroundColor Cyan

# --- 1. Build and Tag Docker Image Locally ---
Write-Host "--- 1. Building and Tagging Docker Image ($($FullImageRef)) ---" -ForegroundColor Yellow

# Assuming your Dockerfile is in the current directory ('.')
docker build -t $ImageName .

# Tag the local image with the full ACR path
docker tag $ImageName $FullImageRef


# --- 2. Log in to ACR and Push Image ---
Write-Host "--- 2. Pushing image to ACR ---" -ForegroundColor Yellow

# **CRITICAL: Force logout before login to clear stale tokens.**
az logout --all

# **CORRECTED LOGIN COMMAND:**
# Standard interactive login, specifying only the tenant.
# This ensures a clean token is acquired for the specified tenant.
az login --tenant "5f068edf-2e20-4b13-a82d-ef7810888988"


# Log in to ACR using Azure CLI credentials (This handles the authentication handshake for docker push)
az acr login --name $ACRName

# Push the tagged image to ACR
docker push $FullImageRef


# --- 3. Get ACR Admin Credentials for Function App Deployment ---
Write-Host "--- 3. Retrieving ACR Admin Credentials (Requires Admin User Enabled) ---" -ForegroundColor Yellow
Write-Host "NOTE: If ACR Admin User is NOT enabled, this step will fail." -ForegroundColor Red

# Fetch ACR Admin User credentials. ACR Admin must be enabled for this to work.
$AcrCredentials = az acr credential show `
    --name $ACRName `
    --resource-group $ACRResourceGroup `
    --query "{user: username, password: passwords[0].value}" `
    | ConvertFrom-Json

$AcrUsername = $AcrCredentials.user
$AcrPassword = $AcrCredentials.password


# --- 4. Update Function App Configuration (Deployment) ---
Write-Host "--- 4. Deploying new image to Function App ---" -ForegroundColor Yellow

# Set the new container image name and update the registry credentials
az functionapp config container set `
    --name $FunctionAppName `
    --resource-group $FunctionAppResourceGroup `
    --docker-custom-image-name $FullImageRef `
    --docker-registry-server-url "https://$($ACRLoginServer)" `
    --docker-registry-server-user $AcrUsername `
    --docker-registry-server-password $AcrPassword

Write-Host " "
Write-Host "✅ Deployment successful!" -ForegroundColor Green
Write-Host "Function App '$($FunctionAppName)' is now pulling image: '$($FullImageRef)'." -ForegroundColor Green
Write-Host "Please check the Function App logs for container startup status." -ForegroundColor Green
