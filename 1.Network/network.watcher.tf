# Copyright (c) Microsoft Corporation.
# Licensed under the MIT License.

################################################################################################
# Network Watcher (https://learn.microsoft.com/azure/network-watcher/network-watcher-overview) #
################################################################################################

resource azurerm_network_watcher main {
  for_each            = toset(distinct([for virtualNetwork in local.virtualNetworks : virtualNetwork.location]))
  name                = "NetworkWatcher"
  location            = each.value
  resource_group_name = "HPC.Network.${each.value}"
  depends_on = [
    azurerm_resource_group.network_regions
  ]
}
