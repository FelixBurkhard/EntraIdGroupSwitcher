# EntraId Group Switcher

A PowerShell utility for managing Microsoft Entra ID (formerly Azure AD) group memberships.
This tool allows you to quickly switch a user between predefined Entra ID groups, ensuring the user is only a member of one group at a time from a configured set.

## Features

- 🔄 **Automatic Group Switching**: Automatically adds a user to the target group and removes them from other configured groups
- 👤 **Flexible User Selection**: Switch groups for the current logged-in user or specify a different user by email
- ⚙️ **Configuration-Based**: Define your groups once in a JSON configuration file

## Prerequisites

- **Azure CLI** installed and configured ([Download here](https://docs.microsoft.com/en-us/cli/azure/install-azure-cli))
- **PowerShell** (Windows PowerShell 5.1+ or PowerShell 7+)
- **Permissions**: Appropriate permissions in Entra ID to manage group memberships for all the specified groups

## Installation

1. Clone or download this repository:
  
   ```powershell
   git clone <repository-url>
   cd EntraIdGroupSwitcher
   ```

2. Ensure you're logged into Azure CLI:

   ```powershell
   az login
   ```

3. Configure your groups (see [Configuration](#configuration) section below)

## Configuration

Edit the `groups.json` file to define your Entra ID groups. Each group requires:

- **id**: The Entra ID group object ID (GUID)
- **name**: A friendly name for the group (used as the parameter when running the script)

### Example Configuration

```json
[
    {"id": "11111111-1111-1111-1111-111111111111", "name": "Developers"},
    {"id": "22222222-2222-2222-2222-222222222222", "name": "QA"},
    {"id": "33333333-3333-3333-3333-333333333333", "name": "Production"}
]
```

### Finding Group IDs

To find a group's object ID in Azure Portal:

1. Navigate to **Azure Active Directory** → **Groups**
2. Select your group
3. Copy the **Object ID** from the overview page

Or use Azure CLI:

```powershell
az ad group list --display-name "YourGroupName" --query "[].id" -o tsv
```

## Usage

### Basic Usage (Current User)

Switch the currently logged-in user to a specified group:

```powershell
.\switcher.ps1 <GroupName>
```

**Example:**

```powershell
.\switcher.ps1 Developers
```

### Switching Groups for Another User

Specify a user by their email address:

```powershell
.\switcher.ps1 <GroupName> <UserEmail>
```

**Example:**

```powershell
.\switcher.ps1 QA john.doe@contoso.com
```

### Using a Custom Configuration File

Specify a different configuration file path:

```powershell
.\switcher.ps1 <GroupName> -ConfigPath "C:\path\to\custom-groups.json"
```

**Example:**

```powershell
.\switcher.ps1 Production -ConfigPath "C:\configs\prod-groups.json"
```

### Parameters

| Parameter | Required | Position | Description |
|-----------|----------|----------|-------------|
| `GroupName` | Yes | 0 | The name of the group to switch to (must match a name in your configuration) |
| `UserEmail` | No | 1 | The email address of the user to switch groups for. If omitted, uses the current logged-in user. |
| `ConfigPath` | No | Named | Path to a custom configuration JSON file. If omitted, uses `groups.json` in the script directory. |

## How It Works

1. **Reads Configuration**: Loads the group definitions from `groups.json`
2. **Identifies User**: Gets the current user's email or uses the provided email
3. **Validates Target Group**: Checks that the specified group exists in Entra ID
4. **Manages Memberships**:
   - Adds the user to the target group (if not already a member)
   - Removes the user from all other configured groups (if they are members)
   - Skips groups where the user is already correctly positioned

## Example Scenarios

### Scenario 1: Developer Switching Between Environments

A developer needs to switch between different developments for testing:

```powershell
# Switch to development environment
.\switcher.ps1 Development

# Switch to QA environment for testing
.\switcher.ps1 QA

# Switch to production (with appropriate permissions)
.\switcher.ps1 Production
```

### Scenario 2: Developer Switching Between Roles

A developer needs to switch between different user roles for testing:

```powershell
# Simulate admin user
.\switcher.ps1 Admin

# Simulate readonly user
.\switcher.ps1 Reader
```

**Note**: This tool is designed for scenarios where users need to be in exactly one group from a set of mutually exclusive groups. If your use case requires users to be in multiple groups simultaneously, this tool may need modification.
