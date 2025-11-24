[CmdletBinding()]
param(
    # The Entra ID group you want to switch to
    [Parameter(Mandatory = $true, Position = 0)]
    [string] $GroupName,

    # The user email to switch groups for. If not specified, uses the current logged-in user.
    [Parameter(Mandatory = $false, Position = 1)]
    [string] $UserEmail,

    # The path to the configuration JSON file. If not specified, uses 'groups.json' in the script directory.
    [Parameter(Mandatory = $false)]
    [string] $ConfigPath
)

function Get-CurrentUserEmail()
{
    $currentUserEmail = az account show --query "user.name" -o tsv
    if ([string]::IsNullOrEmpty($currentUserEmail)) {
        Write-Error "Could not determine current user. Please ensure you are logged in to Azure CLI."
        exit 1
    }
    return $currentUserEmail
}

function Get-UserObjectId()
{
    param([string]$UserEmail)
    try {
        $userId = az ad user show --id $UserEmail --query "id" -o tsv 2>$null
        if ([string]::IsNullOrEmpty($userId)) {
            Write-Error "User with email '$UserEmail' not found in Azure AD."
            exit 1
        }
        return $userId
    }
    catch {
        Write-Error "Failed to get user object ID for '$UserEmail'. Error: $($_.Exception.Message)"
        exit 1
    }
}

function Test-GroupExists()
{
    param([string]$GroupId)
    az ad group show --group $GroupId > $null 2>&1
    if ($LASTEXITCODE -ne 0) {
        return $false
    }
    return $true
}

function Get-Config()
{
    param([string]$ConfigPath)
    
    if ([string]::IsNullOrEmpty($ConfigPath)) {
        $configPath = Join-Path -Path $PSScriptRoot -ChildPath "groups.json"
    }
    else {
        $configPath = $ConfigPath
    }
    
    if (-not (Test-Path $configPath)) {
        Write-Error "Configuration file not found at path: $configPath"
        exit 1
    }

    try {
        Write-Host "Reading configuration file from: $configPath"
        $configContent = Get-Content -Path $configPath -Raw
        $config = $configContent | ConvertFrom-Json
        Write-Debug "Successfully read configuration file from: $configPath"
        return $config
    }
    catch {
        Write-Error "Failed to read or parse configuration file. Error: $($_.Exception.Message)"
        exit 1
    }
}

function Test-UserIsInGroup()
{
    param(
        [string]$UserId,
        [string]$GroupId
    )
    $isMember = az ad group member check --group $GroupId --member-id $UserId --query "value" -o tsv 2>$null
    return $isMember
}

function Add-UserToGroup()
{
    param(
        [string]$UserId,
        [string]$GroupId
    )
    az ad group member add --group $GroupId --member-id $UserId > $null 2>&1
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Failed to add user to group with ID '$GroupId'."
        exit 1
    }
}

function Remove-UserFromGroup()
{
    param(
        [string]$UserId,
        [string]$GroupId
    )
    az ad group member remove --group $GroupId --member-id $UserId > $null 2>&1
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Failed to remove user from group with ID '$GroupId'."
        exit 1
    }
}

try {
    $config = Get-Config -ConfigPath $ConfigPath
    $targetGroup = $config.Where({$_.name -eq $GroupName})
    if ( -not $targetGroup) {
        Write-Error "Group '$GroupName' not found in configuration."
        exit 1
    }
    
    # Use provided UserEmail parameter or get current user if not specified
    if ([string]::IsNullOrEmpty($UserEmail)) {
        $UserEmail = Get-CurrentUserEmail
        Write-Host "No user email specified. Using current logged-in user: $UserEmail"
    }
    else {
        Write-Host "Switching groups for specified user: $UserEmail"
    }
    
    $userId = Get-UserObjectId -UserEmail $UserEmail
    foreach ($group in $config)
    {
        $groupExists = Test-GroupExists -GroupId $targetGroup.id
        if(-not $groupExists) {
            Write-Warning "Group with ID '$($targetGroup.id)' does not exist in Azure AD. Please check the configuration and that you are logged in to the correct tenant."
            continue
        }
        $userInGroup = Test-UserIsInGroup -UserId $userID -GroupId $group.id
        if(($group.id -eq $targetGroup.id) -and ($userInGroup -eq $false))
        {
            Write-Host "Adding user to group '$($group.name)'..."
            Add-UserToGroup -UserId $userID -GroupId $group.id
        }
        elseif (($group.id -eq $targetGroup.id) -and ($userInGroup -eq $true))
        {
            Write-Host "User already is in group '$($group.name)'..."
        }
        elseif(($group.id -ne $targetGroup.id) -and ($userInGroup -eq $true))
        {
            Write-Host "Removing user from group '$($group.name)'..."
            Remove-UserFromGroup -UserId $userID -GroupId $group.id
        }
        elseif(($group.id -ne $targetGroup.id) -and ($userInGroup -eq $false))
        {
            Write-Host "User is not in group '$($group.name)'..."
        }
    }
}

catch {
    Write-Error "An error occurred: $($_.Exception.Message)"
    exit 1
}
