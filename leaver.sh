#!/bin/bash
# leaver.sh — revoke all Azure access for a departing user
# Usage: bash leaver.sh <user-principal-name>
# Example: bash leaver.sh dev.user@contoso.com

set -e

UPN="$1"
if [ -z "$UPN" ]; then
  echo "ERROR: provide a UPN. Usage: bash leaver.sh user@domain.com"
  exit 1
fi

echo "=== Leaver process started for: $UPN ==="
echo "Timestamp: $(date -u)"

# Step 1: Get the user's object ID
USER_ID=$(az ad user show --id "$UPN" --query id -o tsv 2>/dev/null)
if [ -z "$USER_ID" ]; then
  echo "ERROR: user $UPN not found in Entra ID"
  exit 1
fi
echo "User object ID: $USER_ID"

# Step 2: Disable the account immediately (fastest mitigation)
echo "--- Disabling account..."
az ad user update --id "$USER_ID" --account-enabled false
echo "Account disabled."

# Step 3: Export all current RBAC assignments before revoking (audit trail)
echo "--- Exporting RBAC assignments..."
az role assignment list --assignee "$USER_ID" --all \
  --query "[].{Scope:scope, Role:roleDefinitionName}" \
  --output json > "leaver-audit-$UPN-$(date +%Y%m%d).json"
echo "Assignments exported to leaver-audit-$UPN-$(date +%Y%m%d).json"

# Step 4: Revoke ALL Azure RBAC assignments across all scopes
echo "--- Revoking RBAC assignments..."
ASSIGNMENTS=$(az role assignment list --assignee "$USER_ID" --all --query "[].id" -o tsv)

if [ -z "$ASSIGNMENTS" ]; then
  echo "No RBAC assignments found."
else
  for ASSIGNMENT_ID in $ASSIGNMENTS; do
    az role assignment delete --ids "$ASSIGNMENT_ID"
    echo "Revoked: $ASSIGNMENT_ID"
  done
fi

# Step 5: Remove from all Entra ID groups
echo "--- Removing from groups..."
GROUPS=$(az ad user get-member-groups --id "$USER_ID" --query "[].id" -o tsv 2>/dev/null || echo "")
if [ -z "$GROUPS" ]; then
  echo "No group memberships found."
else
  for GROUP_ID in $GROUPS; do
    az ad group member remove --group "$GROUP_ID" --member-id "$USER_ID" 2>/dev/null || true
    echo "Removed from group: $GROUP_ID"
  done
fi

# Step 6: Revoke all sign-in sessions (forces re-auth on all devices)
echo "--- Revoking all sign-in sessions..."
az ad user revoke-sign-in-sessions --id "$USER_ID"
echo "All sessions revoked."

echo ""
echo "=== Leaver process complete for: $UPN ==="
echo "Timestamp: $(date -u)"
echo "Audit file: leaver-audit-$UPN-$(date +%Y%m%d).json"
echo "Next step: HR must update the leaver record in ServiceNow/Jira"
SCRIPT

chmod +x leaver.sh
echo "leaver.sh created and ready"