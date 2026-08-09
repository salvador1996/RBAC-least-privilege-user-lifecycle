# RBAC & least-privilege user lifecycle — Project 2

## Overview
This project implements an identity and access management lifecycle for
Azure resources, following the principle of least privilege and BSI
IT-Grundschutz ORP.4 (Identity and Access Management).

## Objectives
- Learn RBAC & least-privilege user lifecycle
- Understand IAM, Roles, Permissions, PIM
- Practice real-world user lifecycle

## Architecture

```mermaid
flowchart TD
    subgraph ENTRA["Entra ID"]
        DEV["dev.user"]
        OPS["ops.user"]
        RO["readonly.user"]
    end

    subgraph PIM["PIM — Privileged Identity Management"]
        ELIG["Eligible: Contributor\nmax 8h · justification required"]
    end

    subgraph RG["Scope: rg-iam-dev-weu-001"]
        R1["Contributor"]
        R2["Reader"]
        R3["Monitoring Contributor"]
        R4["VM Restart Operator"]
        R5["Reader"]

        VM["Virtual Machine"]
        MON["Azure Monitor"]
        RES["Other Resources"]
    end

    subgraph LEAVER["leaver.sh"]
        L1["1. Disable account"]
        L2["2. Export audit JSON"]
        L3["3. Revoke RBAC"]
        L4["4. Remove groups"]
        L5["5. Revoke sessions"]
        L1 --> L2 --> L3 --> L4 --> L5
    end

    DEV -->|activates| ELIG
    ELIG -->|temporary grant| R1
    OPS --> R2
    OPS --> R3
    OPS --> R4
    RO --> R5

    R1 --> RES
    R2 --> RES
    R3 --> MON
    R4 --> VM
    R5 --> RES

    RO -.->|leaver trigger| LEAVER

    style ENTRA fill:#E1F5EE,stroke:#5DCAA5,color:#085041
    style PIM fill:#EEEDFE,stroke:#AFA9EC,color:#3C3489
    style RG fill:#E6F1FB,stroke:#85B7EB,color:#0C447C
    style LEAVER fill:#FAECE7,stroke:#F0997B,color:#4A1B0C
    style ELIG fill:#CECBF6,stroke:#AFA9EC,color:#26215C
    style R1 fill:#CECBF6,stroke:#AFA9EC,color:#26215C
    style R2 fill:#B5D4F4,stroke:#85B7EB,color:#042C53
    style R3 fill:#B5D4F4,stroke:#85B7EB,color:#042C53
    style R4 fill:#B5D4F4,stroke:#85B7EB,color:#042C53
    style R5 fill:#B5D4F4,stroke:#85B7EB,color:#042C53
```


## Technologies Used
- Microsoft Azure
- Azure CLI
- JSON

## Variables

```bash
     SUBSCRIPTION_ID=$(az account show --query id -o tsv)
     TENANT_ID=$(az account show --query tenantId -o tsv)
     DOMAIN=$(az rest --method get --url "https://graph.microsoft.com/v1.0/domains" --query "value[?isDefault].id" -o tsv)
```



## Implementation Steps (look title **Variables**  for any "$VARIABLE")


- create a resource group **rg-iam-dev-weu-00** : 
    + https://github.com/salvador1996/RBAC-least-privilege-user-lifecycle/blob/main/screenshots/image-01_Resource-group-creation.JPG

- Create 3 Entra ID users: "Dev User" , "Ops User", "Readonly User" :
    
    ```bash
    az ad user create \
        --display-name "User Name" \
        --user-principal-name "user.name@$DOMAIN" \
        --password "Temporary_Password" \
        --force-change-password-next-sign-in true \
        --mail-nickname "user.name"
    ```

    + https://github.com/salvador1996/RBAC-least-privilege-user-lifecycle/blob/main/screenshots/image-02-DevUser-Creation.JPG
    + https://github.com/salvador1996/RBAC-least-privilege-user-lifecycle/blob/main/screenshots/image-03-All_User.JPG

- Retrieve and store the object ID and all others necessary variables:
    --> https://github.com/salvador1996/RBAC-least-privilege-user-lifecycle/blob/main/p2-vars.sh
    + https://github.com/salvador1996/RBAC-least-privilege-user-lifecycle/blob/main/screenshots/image-04-Variables-file.JPG 

- Assign built-in roles scoped to **rg-iam-dev-weu-00** :
    ```bash
      az role assignment create \
        --assignee $USER_ID \
        --role "ROLE" \
        --scope "SCOPE"
    ```

    + https://github.com/salvador1996/RBAC-least-privilege-user-lifecycle/blob/main/screenshots/image-05-role-assignment-Dev_User.JPG 
    + https://github.com/salvador1996/RBAC-least-privilege-user-lifecycle/blob/main/screenshots/image-06-role-assignment-Ops_User.JPG

- Write and Assign a custom role **VM restart role** :
    --> https://github.com/salvador1996/RBAC-least-privilege-user-lifecycle/blob/main/vm-restart-role.json

    + Replace the placeholder with your real subscription ID
      ```bash
        sed -i "s/PLACEHOLDER/$SUBSCRIPTION_ID/" vm-restart-role.json
      ```

    + Create the custom role
      ```bash
        az role definition create --role-definition vm-restart-role.json
      ```

    + Assign it to the USER
        ```bash
            az role assignment create \
              --assignee "USER_ID" \
              --role "VM Restart Operator" \
              --scope "SCOPE"
        ```
        + https://github.com/salvador1996/RBAC-least-privilege-user-lifecycle/blob/main/screenshots/image-09-all-user-and-roles.JPG
        + https://github.com/salvador1996/RBAC-least-privilege-user-lifecycle/blob/main/screenshots/image-10-OPS_USER-Roles.JPG

- Configure just-in-time access with PIM (i didn't test it)

- Script the leaver process — revoke all access:
    --> https://github.com/salvador1996/RBAC-least-privilege-user-lifecycle/blob/main/leaver.sh

   - Run the learver Script for "Readonly User" 
    + https://github.com/salvador1996/RBAC-least-privilege-user-lifecycle/blob/main/screenshots/image-11-Readonly_user-Script-execution.JPG
    + https://github.com/salvador1996/RBAC-least-privilege-user-lifecycle/blob/main/screenshots/image-12-Verification-of-Leaver-Script.JPG

   - Check the Audit File that was created
    --> https://github.com/salvador1996/RBAC-least-privilege-user-lifecycle/blob/main/leaver-audit-readonly.user@salvadorpouatougmx.onmicrosoft.com-20260807.json
    + https://github.com/salvador1996/RBAC-least-privilege-user-lifecycle/blob/main/screenshots/image-13-Audit_file.JPG





## MY LEARNING JOURNEY

### RBAC & least-privilege user lifecycle - Troubles & Solutions (My Learning Journey)

This section documents the problems I ran into while learning, and how I solved them. 
I'm a beginner, so this is written from that perspective — I'm sharing it in case it helps someone else learning the same way.

#### 1. Variable Not Interpreted in JSON File

 - Problem:
    While creating a custom role, I initially used the variable **$SUBSCRIPTION_ID** directly inside the **JSON file**. This did not work because Azure CLI does not interpret shell variables inside JSON files.
    + https://github.com/salvador1996/RBAC-least-privilege-user-lifecycle/blob/main/screenshots/image-07-Problem-at-Custom-Role-Definition.JPG

 - Resolution:
  I replaced the variable in the JSON file with a placeholder value **PLACEHOLDER** and dynamically injected the actual value using the following command before creating the role:

  ```bash
    sed -i "s/PLACEHOLDER/$SUBSCRIPTION_ID/" vm-restart-role.json
  ```
  This ensures the correct subscription ID is inserted into the file before execution.
  + https://github.com/salvador1996/RBAC-least-privilege-user-lifecycle/blob/main/screenshots/image-08-Custom-Role-Creation.JPG

### 2. Feature Limitations on Azure Free Subscription

 - Problem:
    Some features could not be tested due to limitations of the Azure Free Subscription:

    + Privileged Identity Management (PIM)
    + Audit with Access Reviews (Identity Governance)

 - Note
    These features require higher-tier Azure AD (Microsoft Entra ID) licenses and are not available in the free tier.

## What I Learned

- IAM fundamentals — Understanding how Azure manages identities, access, and permissions.
- RBAC — Learned how Azure roles control what users can do and where they can do it.
- Least privilege — Granting users only the permissions they actually need.
- Roles & permissions — Understanding the difference between a role and the permissions assigned by that role.
- User lifecycle — Understanding how access should be managed when users join, change roles, or leave.
- Access revocation — Learned why removing a user's access is an important part of the offboarding process.
- PIM — Learned how Privileged Identity Management can provide controlled, time-limited access to privileged roles.
- Custom roles — Learned how to define specific permissions for a role instead of relying only on built-in roles.
- Troubleshooting — Learned to investigate why permissions or configurations fail instead of simply changing commands.
- Azure limitations — Learned that some identity governance features require specific Microsoft Entra ID licensing and cannot be fully tested with my Free subscription.


## About Me

I am an "IT-Systemelektroniker" trainee in Cologne aiming to become a Cloud Engineer by 2029. I am new to Cloud Computing
and i choose to learn Azure first. I like to learn by doing projects instead of looking at videos or reading tutorials.
This Project is my very second project and i plan to do others projects to continue my learning and improve my skill. 