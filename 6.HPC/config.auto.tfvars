# Copyright (c) Microsoft Corporation.
# Licensed under the MIT License.

resourceGroupName = "HPC"

###############################################################################################
# CycleCloud Workspace for Slurm (https://learn.microsoft.com/azure/cyclecloud/overview-ccws) #
###############################################################################################

ccWorkspace = {
  enable = false
  entraId = {
    enable = false
    app = {
      clientId = "6f74d27f-4199-4893-aae0-110a90ddfaf1"
    }
  }
  cycleCloud = {
    cluster = {
      name = "CCWS"
    }
    machine = {
      name = "ccws"
      size = "Standard_D4as_v5"
      updateManager = {
        enable = false
      }
    }
  }
  loginNode = {
    size     = "Standard_D4as_v5"
    maxNodes = 3
    image = {
      type = "cycle.image.ubuntu24"
      custom = {
        enable         = false
        definitionName = "x64Lnx"
        versionId      = "1.1.0"
      }
    }
    updateManager = {
      enable = true
    }
  }
  scheduler = {
    size = "Standard_D4as_v5"
    image = {
      type = "cycle.image.ubuntu24"
      custom = {
        enable         = false
        definitionName = "x64Lnx"
        versionId      = "1.0.0"
      }
    }
    updateManager = {
      enable = true
    }
  }
  slurm = {
    version = "25.05.2"
    partition = {
      hpc = {
        nodeSize = "Standard_HX176rs"
        maxNodes = 3
        image = {
          type = "almalinux9"
          custom = {
            enable         = false
            definitionName = "x64Lnx"
            versionId      = "2.0.0"
          }
        }
        availabilityZone = [
          "1"
        ]
      }
      htc = {
        nodeSize = "Standard_D16as_v5"
        maxNodes = 3
        useSpot  = false
        image = {
          type = "almalinux9"
          custom = {
            enable         = false
            definitionName = "x64Lnx"
            versionId      = "2.0.0"
          }
        }
        availabilityZone = [
          "1"
        ]
      }
      gpu = {
        nodeSize = "Standard_NC40ads_H100_v5"
        maxNodes = 3
        image = {
          type = "almalinux9"
          custom = {
            enable         = false
            definitionName = "x64Lnx"
            versionId      = "2.3.0"
          }
        }
        availabilityZone = [
          "1"
        ]
      }
    }
    jobAccounting = {
      enable = true
      mySql = {
        fqdn = "aihpc.mysql.database.azure.com"
      }
    }
    healthCheck = {
      enable = true
    }
    startCluster = false
  }
  openOnDemand = {
    enable       = false
    size         = "Standard_D4as_v5"
    userDomain   = "aihpc.com"
    startCluster = false
    image = {
      type = "cycle.image.ubuntu24"
      custom = {
        enable         = false
        definitionName = "x64Lnx"
        versionId      = "3.0.0"
      }
    }
  }
  netAppFiles = {
    address      = "10.0.194.4"
    mountOptions = "rw,hard,rsize=262144,wsize=262144,vers=3,tcp,_netdev,nconnect=8"
    exportPath = {
      scheduler = "/sched"
      shared    = "/shared"
    }
  }
  initMachine = {
    size = "Standard_D4as_v5"
    image = {
      publisher = "AlmaLinux"
      product   = "AlmaLinux-HPC"
      name      = "9-HPC-Gen2"
      version   = "Latest"
    }
    osDisk = {
      storageType = "Premium_LRS"
      cachingMode = "ReadWrite"
      sizeGB      = 0
    }
    adminLogin = {
      userName     = ""
      userPassword = ""
      sshKeyPublic = ""
      passwordAuth = {
        disable = true
      }
    }
    autoDelete = {
      enable = true
    }
  }
}

###############################################################################
# Microsoft Discovery (https://learn.microsoft.com/azure/microsoft-discovery) #
###############################################################################

discovery = {
  enable = false
  superComputers = [
    {
      enable = true
      name   = "aihpcd"
      systemPool = {
        size = "Standard_D4s_v6"
      }
      nodePools = [
        {
          enable = true
          name   = "default"
          machine = {
            size     = "Standard_D4s_v6"
            priority = "Regular"
            maxCount = 2
          }
          osDisk = {
            sizeGB = 120
            imageCacheThreshold = {
               lowerPercent = 40
               upperPercent = 60
            }
          }
        }
      ]
      workspaces = [
        {
          enable = true
          name   = "aihpcd"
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
            }
          ]
        }
      ]
      udrOutbound = {
        enable = false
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

##############################################################################
# Update Manager (https://learn.microsoft.com/azure/update-manager/overview) #
##############################################################################

updateManager = {
  enable = false
  name   = "aihpc"
  guestPatch = {
    window = {
      timeZone      = "UTC"
      duration      = "01:30"
      recurrence    = "Day"
      startDateTime = "2026-01-01 00:00"
    }
    userMode = {
      classifications = {
        linux = [
          "Critical",
          "Security",
          "Other"
        ]
        windows = [
          "Critical",
          "Security",
          "UpdateRollup",
          "FeaturePack",
          "ServicePack",
          "Definition",
          "Tools",
          "Updates"
        ]
      }
      reboot = "IfRequired"
    }
  }
}

#############################################################################
# AKS Automatic (https://learn.microsoft.com/azure/aks/intro-aks-automatic) #
#############################################################################

aksAutomatic = {
  enable = false
  name   = "aihpc"
}

#########################
# Dependency References #
#########################

managedIdentity = { # https://learn.microsoft.com/entra/identity/managed-identities-azure-resources/overview
  name              = "aihpc"
  resourceGroupName = "HPC.Identity"
}

keyVault = { # https://learn.microsoft.com/azure/key-vault/general/overview
  name              = "aihpc"
  resourceGroupName = "HPC"
  secretName = {
    adminUsername = "adminUsername"
    adminPassword = "adminPassword"
    sshKeyPublic  = "sshKeyPublic"
    sshKeyPrivate = "sshKeyPrivate"
  }
}

networkSecurityPerimeter = { # https://learn.microsoft.com/azure/private-link/network-security-perimeter-concepts
  name               = "aihpc"
  profileName        = "default"
  resourceGroupName  = "HPC.Network"
  resourceAccessMode = "Enforced"
}

monitor = { # https://learn.microsoft.com/azure/azure-monitor/monitor-overview
  enable = true
  workspace = {
    name              = "aihpc"
    resourceGroupName = "HPC.Monitor"
  }
  grafanaDashboard = {
    name              = "aihpc"
    resourceGroupName = "HPC.Monitor"
  }
}

virtualNetwork = { # https://learn.microsoft.com/azure/virtual-network/virtual-networks-overview
  name               = "HPC"
  resourceGroupName  = "HPC.Network.UKSouth"
  subnetNameCycle    = "CycleCloud"
  subnetNameCluster  = "Cluster"
  subnetNameAIDiscovery = {
    storage     = "Storage"
    compute     = "AKSSystem"
    computePool = "AKSCluster"
    search      = "AISearch"
    agent       = "AIAgent"
    workspace   = "AIWorkspace"
    endpoint    = "AIDiscovery"
  }
  privateDnsZone = {
    name              = "privatelink.blob.core.windows.net"
    resourceGroupName = "HPC.Network"
  }
  spokes = [
    {
      enable            = false
      resourceGroupName = "HPC.Network.EastUS"
      location          = "EastUS"
      nfs = {
        enable       = false
        ipAddress    = ""
        exportPath   = ""
        mountOptions = "ro,hard,rsize=262144,wsize=262144,vers=3,tcp,_netdev,nconnect=8"
      }
    },
    {
      enable            = false
      resourceGroupName = "HPC.Network.EastUS2"
      location          = "EastUS2"
      nfs = {
        enable       = false
        ipAddress    = ""
        exportPath   = ""
        mountOptions = "ro,hard,rsize=262144,wsize=262144,vers=3,tcp,_netdev,nconnect=8"
      }
    }
  ]
}

computeGallery = { # https://learn.microsoft.com/azure/virtual-machines/compute-galleries
  name              = "aihpc"
  resourceGroupName = "HPC.Image.Gallery"
}

storageAccount = { # https://learn.microsoft.com/azure/storage/common/storage-account-overview
  name              = "aihpc1"
  resourceGroupName = "HPC.Storage"
}

storageAccountDiscovery = { # https://learn.microsoft.com/azure/storage/common/storage-account-overview
  name              = "aihpcd"
  resourceGroupName = "HPC.Storage"
}

mySqlFlexibleServer = { # https://learn.microsoft.com/azure/mysql/flexible-server/overview
  name              = "aihpc"
  resourceGroupName = "HPC.Data"
}
