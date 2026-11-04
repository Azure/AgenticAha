# Copyright (c) Microsoft Corporation.
# Licensed under the MIT License.

resourceGroupName = "HPC"

###############################################################################
# Microsoft Discovery (https://learn.microsoft.com/azure/microsoft-discovery) #
###############################################################################

discovery = {
  regionOverride = {
    enable = true
    home   = "EastUS"
  }
  supercomputers = [
    {
      enable = true
      name   = "aihpcd1"
      udrOutbound = {
        enable = true
      }
      systemPool = {
        nodeSize = "Standard_D4s_v6"
      }
      nodePools = [
        {
          enable = true
          name   = "user"
          node = {
            size     = "Standard_D4s_v6"
            priority = "Regular"
            osDisk = {
              sizeGB = 120
              imageCacheThreshold = {
                lowerPercent = 40
                upperPercent = 60
              }
            }
            count = {
              min = 0
              max = 2
            }
          }
        }
      ]
    },
    {
      enable = false
      name   = "aihpcd2"
      udrOutbound = {
        enable = true
      }
      systemPool = {
        nodeSize = "Standard_D4s_v6"
      }
      nodePools = [
        {
          enable = true
          name   = "user"
          node = {
            size     = "Standard_D4s_v6"
            priority = "Regular"
            osDisk = {
              sizeGB = 120
              imageCacheThreshold = {
                lowerPercent = 40
                upperPercent = 60
              }
            }
            count = {
              min = 0
              max = 2
            }
          }
        }
      ]
    }
  ]
  workspaces = [
    {
      enable = false
      name   = "aihpcd"
      supercomputer = {
        names = [
          "aihpcd1",
          #"aihpcd2"
        ]
      }
      chatModels = [
        {
          enable = true
          format = "OpenAI"
          name   = "gpt-5.4"
        }
      ]
      projects = [
        {
          enable = true
          name   = "project1"
        },
        {
          enable = false
          name   = "project2"
        }
      ]
    }
  ]
  bookshelves = [
    {
      enable = false
      name   = "bookshelf1"
    }
  ]
  tools = [
    {
      enable    = false
      name      = "tool1"
      variables = ""
      definition = {
        content = ""
        version = ""
      }
    }
  ]
}

##########################################################################################################
# Microsoft Foundry (https://learn.microsoft.com/azure/ai-foundry/what-is-azure-ai-foundry?view=foundry) #
#                   (https://learn.microsoft.com/azure/ai-foundry/concepts/architecture?view=foundry)    #
##########################################################################################################

foundry = {
  enable = false
  name   = "aihpc"
  tier   = "S0"
  subDomain = {
    name = "maihpc"
  }
  projects = [
    {
      enable      = true
      name        = "Project1"
      displayName = "AI Project 1"
      description = ""
    },
    {
      enable      = true
      name        = "Project2"
      displayName = "AI Project 2"
      description = ""
    }
  ]
}

####################################################################################
# AI Search (https://learn.microsoft.com/azure/search/search-what-is-azure-search) #
####################################################################################

search = {
  enable         = false
  name           = "aihpc"
  tier           = "basic"
  hostingMode    = "default"
  replicaCount   = 1
  partitionCount = 1
}

#########################
# Dependency References #
#########################

managedIdentity = { # https://learn.microsoft.com/entra/identity/managed-identities-azure-resources/overview
  name              = "aihpc-centralus"
  resourceGroupName = "HPC.Identity"
}

networkSecurityPerimeter = { # https://learn.microsoft.com/azure/private-link/network-security-perimeter-concepts
  name               = "aihpc"
  profileName        = "default"
  resourceGroupName  = "HPC"
  resourceAccessMode = "Enforced"
}

virtualNetwork = { # https://learn.microsoft.com/azure/virtual-network/virtual-networks-overview
  name              = "HPC"
  resourceGroupName = "HPC.Network.CentralUS"
  subnetName = {
    compute     = "AKSSystem"
    computeAPI  = "AKSAPI"
    computePool = "AKSCluster"
    workspace   = "AIWorkspace"
    endpoint    = "AIEndpoint"
    agent       = "AIAgent"
    search      = "AISearch"
  }
  privateDnsZone = {
    name              = "privatelink.blob.core.windows.net"
    resourceGroupName = "HPC.Network"
  }
}

storageAccount = { # https://learn.microsoft.com/azure/storage/common/storage-account-overview
  name              = "aihpcd"
  resourceGroupName = "HPC.Storage"
}

netAppFilesVolume = { # https://learn.microsoft.com/azure/azure-netapp-files/azure-netapp-files-introduction
  enable            = true
  name              = "shared"
  poolName          = "flex"
  accountName       = "aihpc"
  resourceGroupName = "HPC.Storage.NetAppFiles"
}
