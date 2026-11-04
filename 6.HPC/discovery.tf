# Copyright (c) Microsoft Corporation.
# Licensed under the MIT License.

###############################################################################################################
# Microsoft Discovery   (https://learn.microsoft.com/azure/microsoft-discovery)                               #
# Key Scenarios         (https://learn.microsoft.com/azure/microsoft-discovery/overview-key-scenarios)        #
# Service Architecture  (https://learn.microsoft.com/azure/microsoft-discovery/overview-service-architecture) #
# Security & Compliance (https://learn.microsoft.com/azure/microsoft-discovery/concept-security-overview)     #
# Role Assignments      (https://learn.microsoft.com/azure/microsoft-discovery/concept-role-assignments)      #
###############################################################################################################

variable discovery {
  type = object({
    regionOverride = object({
      enable = bool
      home   = string
    })
    supercomputers = list(object({
      enable = bool
      name   = string
      udrOutbound = object({
        enable = bool
      })
      systemPool = object({
        nodeSize = string
      })
      nodePools = list(object({
        enable = bool
        name   = string
        node = object({
          size     = string
          priority = string
          osDisk = object({
            sizeGB = number
            imageCacheThreshold = object({
              lowerPercent = number
              upperPercent = number
            })
          })
          count = object({
            min = number
            max = number
          })
        })
      }))
    }))
    workspaces = list(object({
      enable = bool
      name   = string
      supercomputer = object({
        names = list(string)
      })
      chatModels = list(object({
        enable = bool
        format = string
        name   = string
      }))
      projects = list(object({
        enable = bool
        name   = string
      }))
    }))
    bookshelves = list(object({
      enable = bool
      name   = string
    }))
    tools = list(object({
      enable    = bool
      name      = string
      variables = string
      definition = object({
        content = string
        version = string
      })
    }))
  })
}

locals {
  discoveryRestApiVersion = "@2026-06-01"
  discoveryControlPlaneId = "7c911d10-3c81-4776-81cf-4a2830588cca"
  discoverySupercomputers = [
    for supercomputer in var.discovery.supercomputers : merge(supercomputer, {
        key = supercomputer.name
    }) if supercomputer.enable
  ]
  discoverySupercomputerNodePools = flatten([
    for supercomputer in local.discoverySupercomputers : [
      for nodePool in supercomputer.nodePools : merge(nodePool, {
        key      = "${supercomputer.key}.${nodePool.name}"
        parentId = azapi_resource.discovery_computer[supercomputer.key].id
        location = azapi_resource.discovery_computer[supercomputer.key].location
      }) if nodePool.enable
    ]
  ])
  discoveryWorkspaces = [
    for workspace in var.discovery.workspaces : merge(workspace, {
      key = workspace.name
      supercomputerIds = [
        for supercomputerName in workspace.supercomputer.names : azapi_resource.discovery_computer[supercomputerName].id
      ]
    }) if workspace.enable
  ]
  discoveryWorkspaceChatModels = flatten([
    for workspace in local.discoveryWorkspaces : [
      for chatModel in workspace.chatModels : merge(chatModel, {
        key      = "${workspace.key}.${chatModel.name}"
        parentId = azapi_resource.discovery_workspace[workspace.key].id
        location = azapi_resource.discovery_workspace[workspace.key].location
      }) if chatModel.enable
    ]
  ])
  discoveryWorkspaceProjects = flatten([
    for workspace in local.discoveryWorkspaces : [
      for project in workspace.projects : merge(project, {
        key      = "${workspace.key}.${project.name}"
        parentId = azapi_resource.discovery_workspace[workspace.key].id
        location = azapi_resource.discovery_workspace[workspace.key].location
      }) if project.enable
    ]
  ])
  discoveryBookshelves = [
    for bookshelf in var.discovery.bookshelves : merge(bookshelf, {
      key = bookshelf.name
    }) if bookshelf.enable
  ]
  discoveryTools = [
    for tool in var.discovery.tools : merge(tool, {
      key = tool.name
    }) if tool.enable
  ]
  discoveryTags = {
    "discovery.overridemrgregion" = var.discovery.regionOverride.enable ? data.azurerm_virtual_network.main.location : null
  }
  discoveryTagsSupercomputer = merge(local.discoveryTags, {
    "discovery.enableprivatecluster" = true
  })
  discoveryTagsWorkspace = merge(local.discoveryTags, {
    "discovery.workbench.enableExtensions"     = true
    "discovery.workbench.enableGhcpAiFeatures" = false
  })
  discoveryContributorIds = [
    data.azurerm_user_assigned_identity.main.principal_id,
    data.azurerm_client_config.current.object_id
  ]
}

resource azurerm_role_assignment discovery_network_contributor {
  role_definition_name = "Network Contributor" # https://learn.microsoft.com/en-us/azure/role-based-access-control/built-in-roles/networking#network-contributor
  principal_id         = local.discoveryControlPlaneId
  scope                = "/subscriptions/${data.azurerm_subscription.current.subscription_id}"
}

resource azurerm_role_assignment discovery_reader {
  role_definition_name = "Reader" # https://learn.microsoft.com/azure/role-based-access-control/built-in-roles/privileged#reader
  principal_id         = local.discoveryControlPlaneId
  scope                = "/subscriptions/${data.azurerm_subscription.current.subscription_id}"
}

resource azurerm_role_assignment discovery_contributor {
  for_each = {
    for contributorId in local.discoveryContributorIds : contributorId => contributorId
  }
  role_definition_name = "Microsoft Discovery Platform Contributor"
  principal_id         = each.value
  scope                = azurerm_resource_group.discovery.id
}

resource azurerm_role_assignment discovery_workspace_foundry_user {
  for_each = {
    for workspace in local.discoveryWorkspaces : workspace.key => workspace
  }
  role_definition_name = "Foundry User"
  principal_id         = data.azurerm_client_config.current.object_id
  scope                = "/subscriptions/${data.azurerm_subscription.current.subscription_id}/resourceGroups/${azapi_resource.discovery_workspace[each.value.key].output.properties.managedResourceGroup}"
}

resource azapi_resource discovery_computer {
  for_each = {
    for supercomputer in local.discoverySupercomputers : supercomputer.key => supercomputer
  }
  name      = each.value.name
  type      = "Microsoft.Discovery/supercomputers${local.discoveryRestApiVersion}"
  parent_id = azurerm_resource_group.discovery.id
  location  = azurerm_resource_group.discovery.location
  body = {
    properties = {
      identities = {
        clusterIdentity = {
          id = data.azurerm_user_assigned_identity.main.id
        }
        kubeletIdentity = {
          id = data.azurerm_user_assigned_identity.main.id
        }
        workloadIdentities = {
          "${data.azurerm_user_assigned_identity.main.id}" = {}
        }
      }
      subnetId           = data.azurerm_subnet.ai_compute.id
      systemSku          = each.value.systemPool.nodeSize
      outboundType       = each.value.udrOutbound.enable ? "UserDefinedRouting" : "LoadBalancer"
      managementSubnetId = each.value.udrOutbound.enable ? data.azurerm_subnet.ai_compute_api.id : null
    }
  }
  tags = local.discoveryTagsSupercomputer
  lifecycle {
    replace_triggered_by = [
      terraform_data.discovery_computer
    ]
  }
}

resource terraform_data discovery_computer {
  for_each = {
    for supercomputer in local.discoverySupercomputers : supercomputer.key => supercomputer
  }
  triggers_replace = local.discoveryTagsSupercomputer
  depends_on = [
    azurerm_role_assignment.discovery_network_contributor,
    azurerm_role_assignment.discovery_reader
  ]
}

resource azapi_resource discovery_computer_node_pool {
  for_each = {
    for nodePool in local.discoverySupercomputerNodePools : nodePool.key => nodePool
  }
  name      = each.value.name
  type      = "Microsoft.Discovery/supercomputers/nodePools${local.discoveryRestApiVersion}"
  parent_id = each.value.parentId
  location  = each.value.location
  body = {
    properties = {
      subnetId                 = data.azurerm_subnet.ai_compute_pool.id
      vmSize                   = each.value.node.size
      scaleSetPriority         = each.value.node.priority
      osDiskSizeGb             = each.value.node.osDisk.sizeGB
      imageCacheLowerThreshold = each.value.node.osDisk.imageCacheThreshold.lowerPercent
      imageCacheUpperThreshold = each.value.node.osDisk.imageCacheThreshold.upperPercent
      minNodeCount             = each.value.node.count.min
      maxNodeCount             = each.value.node.count.max
    }
  }
  tags = local.discoveryTags
  lifecycle {
    replace_triggered_by = [
      terraform_data.discovery_computer_node_pool
    ]
  }
}

resource terraform_data discovery_computer_node_pool {
  for_each = {
    for nodePool in local.discoverySupercomputerNodePools : nodePool.key => nodePool
  }
  triggers_replace = local.discoveryTags
}

resource azapi_resource discovery_workspace {
  for_each = {
    for workspace in local.discoveryWorkspaces : workspace.key => workspace
  }
  name      = each.value.name
  type      = "Microsoft.Discovery/workspaces${local.discoveryRestApiVersion}"
  parent_id = azurerm_resource_group.discovery.id
  location  = azurerm_resource_group.discovery.location
  body = {
    properties = {
      workspaceIdentity = {
        id = data.azurerm_user_assigned_identity.main.id
      }
      supercomputerIds        = each.value.supercomputerIds
      agentSubnetId           = data.azurerm_subnet.ai_agent.id
      workspaceSubnetId       = data.azurerm_subnet.ai_workspace.id
      privateEndpointSubnetId = data.azurerm_subnet.ai_endpoint.id
      publicNetworkAccess     = "Disabled"
    }
  }
  response_export_values = [
    "properties.managedResourceGroup"
  ]
  tags = local.discoveryTagsWorkspace
  lifecycle {
    replace_triggered_by = [
      terraform_data.discovery_workspace
    ]
  }
  timeouts {
    create = "60m"
    update = "60m"
    delete = "60m"
  }
}

resource terraform_data discovery_workspace {
  for_each = {
    for workspace in local.discoveryWorkspaces : workspace.key => workspace
  }
  triggers_replace = local.discoveryTagsWorkspace
}

resource azapi_resource discovery_workspace_chat_model {
  for_each = {
    for chatModel in local.discoveryWorkspaceChatModels : chatModel.key => chatModel
  }
  name      = replace(each.value.name, ".", "-")
  type      = "Microsoft.Discovery/workspaces/chatModelDeployments${local.discoveryRestApiVersion}"
  parent_id = each.value.parentId
  location  = each.value.location
  body = {
    properties = {
      modelFormat = each.value.format
      modelName   = each.value.name
    }
  }
  tags = local.discoveryTags
  lifecycle {
    replace_triggered_by = [
      terraform_data.discovery_workspace_chat_model
    ]
  }
}

resource terraform_data discovery_workspace_chat_model {
  for_each = {
    for chatModel in local.discoveryWorkspaceChatModels : chatModel.key => chatModel
  }
  triggers_replace = local.discoveryTags
}

resource azapi_resource discovery_workspace_storage_container {
  for_each = {
    for project in local.discoveryWorkspaceProjects : project.key => project
  }
  name      = each.value.name
  type      = "Microsoft.Discovery/storageContainers${local.discoveryRestApiVersion}"
  parent_id = azurerm_resource_group.discovery.id
  location  = azurerm_resource_group.discovery.location
  body = {
    properties = {
      storageStore = merge({
        kind = var.netAppFilesVolume.enable ? "AzureNetAppFiles" : "AzureStorageBlob"
      }, var.netAppFilesVolume.enable ? {
        netAppVolumeId = data.azurerm_netapp_volume.main[0].id
      } : {
        storageAccountId = data.azurerm_storage_account.main.id
      })
    }
  }
  tags = local.discoveryTags
  lifecycle {
    replace_triggered_by = [
      terraform_data.discovery_workspace_storage_container
    ]
  }
}

resource terraform_data discovery_workspace_storage_container {
  for_each = {
    for project in local.discoveryWorkspaceProjects : project.key => project
  }
  triggers_replace = local.discoveryTags
}

resource azapi_resource discovery_workspace_project {
  for_each = {
    for project in local.discoveryWorkspaceProjects : project.key => project
  }
  name      = each.value.name
  type      = "Microsoft.Discovery/workspaces/projects${local.discoveryRestApiVersion}"
  parent_id = each.value.parentId
  location  = each.value.location
  body = {
    properties = {
      storageContainerIds = [
        azapi_resource.discovery_workspace_storage_container[each.value.key].id
      ]
    }
  }
  tags = local.discoveryTags
  lifecycle {
    replace_triggered_by = [
      terraform_data.discovery_workspace_project
    ]
  }
  depends_on = [
    azapi_resource.discovery_workspace_chat_model
  ]
}

resource terraform_data discovery_workspace_project {
  for_each = {
    for project in local.discoveryWorkspaceProjects : project.key => project
  }
  triggers_replace = local.discoveryTags
}

resource azapi_resource discovery_bookshelf {
  for_each = {
    for bookshelf in local.discoveryBookshelves : bookshelf.name => bookshelf
  }
  name      = each.value.name
  type      = "Microsoft.Discovery/bookshelves${local.discoveryRestApiVersion}"
  parent_id = azurerm_resource_group.discovery.id
  location  = azurerm_resource_group.discovery.location
  body = {
    properties = {
      workloadIdentities = {
        "${data.azurerm_user_assigned_identity.main.id}" = {}
      }
      searchSubnetId          = data.azurerm_subnet.ai_search.id
      privateEndpointSubnetId = data.azurerm_subnet.ai_endpoint.id
      publicNetworkAccess     = "Disabled"
    }
  }
  tags = local.discoveryTags
  lifecycle {
    replace_triggered_by = [
      terraform_data.discovery_bookshelf
    ]
  }
}

resource terraform_data discovery_bookshelf {
  for_each = {
    for bookshelf in local.discoveryBookshelves : bookshelf.name => bookshelf
  }
  triggers_replace = local.discoveryTags
  depends_on = [
    azurerm_role_assignment.discovery_network_contributor,
    azurerm_role_assignment.discovery_reader
  ]
}

resource azapi_resource discovery_tool {
  for_each = {
    for tool in local.discoveryTools : tool.key => tool
  }
  name      = each.value.name
  type      = "Microsoft.Discovery/tools${local.discoveryRestApiVersion}"
  parent_id = azurerm_resource_group.discovery.id
  location  = azurerm_resource_group.discovery.location
  body = {
    properties = {
      definitionContent = each.value.definition.content
      version           = each.value.definition.version
    }
  }
  tags = local.discoveryTags
  lifecycle {
    replace_triggered_by = [
      terraform_data.discovery_tool
    ]
  }
}

resource terraform_data discovery_tool {
  for_each = {
    for tool in local.discoveryTools : tool.key => tool
  }
  triggers_replace = local.discoveryTags
  depends_on = [
    azurerm_role_assignment.discovery_network_contributor,
    azurerm_role_assignment.discovery_reader
  ]
}

# #############################################################################################
# Private Endpoint (https://learn.microsoft.com/azure/private-link/private-endpoint-overview) #
# #############################################################################################

resource azurerm_private_dns_zone discovery_workspace {
  name                = "privatelink.workspace.discovery.azure.com"
  resource_group_name = azurerm_resource_group.discovery.name
}

resource azurerm_private_dns_zone discovery_bookshelf {
  name                = "privatelink.bookshelf.discovery.azure.com"
  resource_group_name = azurerm_resource_group.discovery.name
}

resource azurerm_private_dns_zone_virtual_network_link discovery_workspace {
  name                = "discovery-workspace"
  private_dns_zone_id = azurerm_private_dns_zone.discovery_workspace.id
  virtual_network_id  = data.azurerm_virtual_network.main.id
}

resource azurerm_private_dns_zone_virtual_network_link discovery_bookshelf {
  name                = "discovery-bookshelf"
  private_dns_zone_id = azurerm_private_dns_zone.discovery_bookshelf.id
  virtual_network_id  = data.azurerm_virtual_network.main.id
}

resource azurerm_private_endpoint discovery_workspace {
  for_each = {
    for workspace in local.discoveryWorkspaces : workspace.key => workspace
  }
  name                = each.value.name
  resource_group_name = azurerm_resource_group.discovery.name
  location            = data.azurerm_virtual_network.main.location
  subnet_id           = data.azurerm_subnet.ai_endpoint.id
  private_service_connection {
    name                           = azapi_resource.discovery_workspace[each.value.key].name
    private_connection_resource_id = azapi_resource.discovery_workspace[each.value.key].id
    is_manual_connection           = false
    subresource_names = [
      "workspace"
    ]
  }
  private_dns_zone_group {
    name = azurerm_private_dns_zone_virtual_network_link.discovery_workspace.name
    private_dns_zone_ids = [
      azurerm_private_dns_zone.discovery_workspace.id
    ]
  }
}

resource azurerm_private_endpoint discovery_bookshelves {
  for_each = {
    for bookshelf in local.discoveryBookshelves : bookshelf.key => bookshelf
  }
  name                = each.value.name
  resource_group_name = azurerm_resource_group.discovery.name
  location            = data.azurerm_virtual_network.main.location
  subnet_id           = data.azurerm_subnet.ai_endpoint.id
  private_service_connection {
    name                           = azapi_resource.discovery_bookshelf[each.value.key].name
    private_connection_resource_id = azapi_resource.discovery_bookshelf[each.value.key].id
    is_manual_connection           = false
    subresource_names = [
      "bookshelf"
    ]
  }
  private_dns_zone_group {
    name = azurerm_private_dns_zone_virtual_network_link.discovery_bookshelf.name
    private_dns_zone_ids = [
      azurerm_private_dns_zone.discovery_bookshelf.id
    ]
  }
}
