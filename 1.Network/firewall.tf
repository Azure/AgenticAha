# Copyright (c) Microsoft Corporation.
# Licensed under the MIT License.

##################################################################
# Firewall (https://learn.microsoft.com/azure/firewall/overview) #
##################################################################

variable firewall {
  type = object({
    enable = bool
    name   = string
    tier   = string
    insights = object({
      enable = bool
      dataRetention = object({
        days = number
      })
    })
    virtualWAN = object({
      enable = bool
    })
  })
}

resource azurerm_firewall_policy main {
  count               = var.firewall.enable ? 1 : 0
  name                = var.firewall.name
  resource_group_name = azurerm_resource_group.network.name
  location            = azurerm_resource_group.network.location
  sku                 = var.firewall.tier
  identity {
    type = "UserAssigned"
    identity_ids = [
      data.azurerm_user_assigned_identity.main.id
    ]
  }
  dynamic insights {
    for_each = var.firewall.insights.enable ? [1] : []
    content {
      default_log_analytics_workspace_id = data.azurerm_log_analytics_workspace.main.id
      retention_in_days                  = var.firewall.insights.dataRetention.days
      enabled                            = true
    }
  }
}

resource azurerm_firewall_policy_rule_collection_group main {
  count              = var.firewall.enable ? 1 : 0
  name               = azurerm_firewall_policy.main[0].name
  firewall_policy_id = azurerm_firewall_policy.main[0].id
  priority           = 100
  network_rule_collection {
    name     = "Internet"
    action   = "Allow"
    priority = 100
    rule {
      name                  = "AllowInternet"
      protocols             = ["TCP","UDP"]
      source_addresses      = ["*"]
      destination_addresses = ["0.0.0.0/0"]
      destination_ports     = ["*"]
    }
  }
}

resource azurerm_public_ip virtual_network {
  count               = var.firewall.enable && !var.firewall.virtualWAN.enable ? 1 : 0
  name                = var.firewall.name
  resource_group_name = local.virtualNetwork.resourceGroup.name
  location            = local.virtualNetwork.resourceGroup.location
  sku                 = "Standard"
  allocation_method   = "Static"
  depends_on = [
    azurerm_resource_group.network
  ]
  lifecycle {
    ignore_changes = [
      ip_tags
    ]
  }
}

resource azurerm_firewall virtual_network {
  count               = var.firewall.enable && !var.firewall.virtualWAN.enable ? 1 : 0
  name                = var.firewall.name
  resource_group_name = azurerm_public_ip.virtual_network[0].resource_group_name
  location            = azurerm_public_ip.virtual_network[0].location
  firewall_policy_id  = azurerm_firewall_policy.main[0].id
  sku_tier            = var.firewall.tier
  sku_name            = "AZFW_VNet"
  ip_configuration {
    name                 = "ipConfig"
    public_ip_address_id = azurerm_public_ip.virtual_network[0].id
    subnet_id            = "${local.virtualNetwork.id}/subnets/AzureFirewallSubnet"
  }
  depends_on = [
    azurerm_subnet_network_security_group_association.main
  ]
}

######################################################################
# Monitor (https://learn.microsoft.com/azure/azure-monitor/overview) #
######################################################################

resource azurerm_monitor_diagnostic_setting virtual_network_firewall {
  count                          = var.firewall.enable && !var.firewall.virtualWAN.enable ? 1 : 0
  name                           = azurerm_firewall.virtual_network[0].name
  target_resource_id             = azurerm_firewall.virtual_network[0].id
  log_analytics_workspace_id     = data.azurerm_log_analytics_workspace.main.id
  log_analytics_destination_type = "Dedicated"
  enabled_log {
    category_group = "AllLogs"
  }
  enabled_metric {
    category = "AllMetrics"
  }
}

###############################################################################################
# Secure Virtual Hub (https://learn.microsoft.com/azure/firewall-manager/secured-virtual-hub) #
###############################################################################################

resource azurerm_firewall virtual_wan {
  count               = var.firewall.enable && var.firewall.virtualWAN.enable ? 1 : 0
  name                = var.firewall.name
  resource_group_name = azurerm_virtual_wan.main[0].resource_group_name
  location            = azurerm_virtual_wan.main[0].location
  firewall_policy_id  = azurerm_firewall_policy.main[0].id
  sku_tier            = var.firewall.tier
  sku_name            = "AZFW_Hub"
  virtual_hub {
    virtual_hub_id = azurerm_virtual_hub.main[local.virtualNetwork.hubName].id
  }
}

resource azurerm_virtual_hub_routing_intent virtual_wan {
  count          = var.firewall.enable && var.firewall.virtualWAN.enable ? 1 : 0
  name           = var.firewall.name
  virtual_hub_id = azurerm_firewall.virtual_wan[0].virtual_hub[0].virtual_hub_id
  routing_policy {
    name         = "InternetTrafficPolicy"
    destinations = ["Internet"]
    next_hop     = azurerm_firewall.virtual_wan[0].id
  }
}
