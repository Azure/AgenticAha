# Copyright (c) Microsoft Corporation.
# Licensed under the MIT License.

#############################################################################################################
# Managed Identity (https://learn.microsoft.com/entra/identity/managed-identities-azure-resources/overview) #
#############################################################################################################

variable managedIdentity {
  type = object({
    name = string
  })
}

locals {
  discoveryControlPlaneObjectId = "7c911d10-3c81-4776-81cf-4a2830588cca" # Microsoft Discovery Control Plane Object ID
}

resource azurerm_user_assigned_identity main {
  name                = var.managedIdentity.name
  resource_group_name = azurerm_resource_group.foundation_identity.name
  location            = azurerm_resource_group.foundation_identity.location
}

resource azurerm_role_assignment contributor {
  role_definition_name = "Contributor" # https://learn.microsoft.com/azure/role-based-access-control/built-in-roles/privileged#contributor
  principal_id         = azurerm_user_assigned_identity.main.principal_id
  scope                = "/subscriptions/${data.azurerm_subscription.current.subscription_id}"
}

resource azurerm_role_definition discovery_network_security_perimeter_joiner {
  name        = "Microsoft Discovery Network Security Perimeter Joiner"
  scope       = "/subscriptions/${data.azurerm_subscription.current.subscription_id}"
  description = "Allows the Microsoft Discovery control plane to create NSP inbound access rules for network-hardened workspaces."
  permissions {
    actions = [
      "Microsoft.Network/networkSecurityPerimeters/joinPerimeterRule/action",
      "Microsoft.Network/locations/networkSecurityPerimeterOperationStatuses/read"
    ]
  }
  assignable_scopes = [
    "/subscriptions/${data.azurerm_subscription.current.subscription_id}"
  ]
}

resource azurerm_role_assignment discovery_network_security_perimeter_joiner {
  role_definition_name = azurerm_role_definition.discovery_network_security_perimeter_joiner.name
  principal_id         = local.discoveryControlPlaneObjectId
  scope                = "/subscriptions/${data.azurerm_subscription.current.subscription_id}"
}

resource azurerm_role_assignment discovery_reader {
  role_definition_name = "Reader" # https://learn.microsoft.com/azure/role-based-access-control/built-in-roles/privileged#reader
  principal_id         = local.discoveryControlPlaneObjectId
  scope                = "/subscriptions/${data.azurerm_subscription.current.subscription_id}"
}
