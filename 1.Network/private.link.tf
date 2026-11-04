# Copyright (c) Microsoft Corporation.
# Licensed under the MIT License.

#######################################################################################
# Private Link (https://learn.microsoft.com/azure/private-link/private-link-overview) #
#######################################################################################

resource azurerm_private_dns_zone storage_blob {
  name                = "privatelink.blob.core.windows.net"
  resource_group_name = azurerm_resource_group.network.name
}

resource azurerm_private_dns_zone storage_file {
  name                = "privatelink.file.core.windows.net"
  resource_group_name = azurerm_resource_group.network.name
}

resource azurerm_private_dns_zone key_vault {
  name                = "privatelink.vaultcore.azure.net"
  resource_group_name = azurerm_resource_group.network.name
}

resource azurerm_private_dns_zone monitor_workspace {
  name                = "privatelink.${lower(local.virtualNetwork.location)}.prometheus.monitor.azure.com"
  resource_group_name = azurerm_resource_group.network.name
}

resource azurerm_private_dns_zone grafana {
  name                = "privatelink.grafana.azure.com"
  resource_group_name = azurerm_resource_group.network.name
}

resource azurerm_private_dns_zone_virtual_network_link storage_blob {
  name                = "storage-blob"
  private_dns_zone_id = azurerm_private_dns_zone.storage_blob.id
  virtual_network_id  = local.virtualNetwork.id
  depends_on = [
    azurerm_virtual_network.main
  ]
}

resource azurerm_private_dns_zone_virtual_network_link storage_file {
  name                = "storage-file"
  private_dns_zone_id = azurerm_private_dns_zone.storage_file.id
  virtual_network_id  = local.virtualNetwork.id
  depends_on = [
    azurerm_virtual_network.main
  ]
}

resource azurerm_private_dns_zone_virtual_network_link key_vault {
  name                = "key-vault"
  private_dns_zone_id = azurerm_private_dns_zone.key_vault.id
  virtual_network_id  = local.virtualNetwork.id
  depends_on = [
    azurerm_virtual_network.main
  ]
}

resource azurerm_private_dns_zone_virtual_network_link monitor_workspace {
  name                = "prometheus"
  private_dns_zone_id = azurerm_private_dns_zone.monitor_workspace.id
  virtual_network_id    = local.virtualNetwork.id
  depends_on = [
    azurerm_virtual_network.main
  ]
}

resource azurerm_private_dns_zone_virtual_network_link grafana {
  name                = "grafana"
  private_dns_zone_id = azurerm_private_dns_zone.grafana.id
  virtual_network_id  = local.virtualNetwork.id
  depends_on = [
    azurerm_virtual_network.main
  ]
}
