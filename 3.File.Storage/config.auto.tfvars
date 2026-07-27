# Copyright (c) Microsoft Corporation.
# Licensed under the MIT License.

resourceGroupName = "HPC.Storage"

###################################################################################
# Storage (https://learn.microsoft.com/azure/storage/common/storage-introduction) #
###################################################################################

storageAccounts = [
  {
    enable               = true
    region               = "UK South"
    name                 = "aihpcd"    # Name must be globally unique (lowercase alphanumeric)
    type                 = "StorageV2" # https://learn.microsoft.com/azure/storage/common/storage-account-overview
    tier                 = "Standard"  # https://learn.microsoft.com/azure/storage/common/storage-account-overview#performance-tiers
    redundancy           = "LRS"       # https://learn.microsoft.com/azure/storage/common/storage-redundancy
    enableHttpsOnly      = true        # https://learn.microsoft.com/azure/storage/common/storage-require-secure-transfer
    enableBlobNfsV3      = false       # https://learn.microsoft.com/azure/storage/blobs/network-file-system-protocol-support
    enableLargeFileShare = false       # https://learn.microsoft.com/azure/storage/files/storage-how-to-create-file-share#advanced
    privateEndpointTypes = [ # https://learn.microsoft.com/azure/storage/common/storage-private-endpoints
      "blob"
    ]
    blobContainers = [ # https://learn.microsoft.com/azure/storage/blobs/storage-blobs-introduction
      {
        enable = true
        name   = "discoveryoutputs"
      }
    ]
    fileShares = [ # https://learn.microsoft.com/azure/storage/files/storage-files-introduction
    ]
    corsRules = [
      {
        allowedHeaders = ["*"]
        allowedMethods = ["GET","HEAD","DELETE","OPTIONS","PUT"]
        allowedOrigins = ["https://studio.discovery.microsoft.com","https://vscode.dev","https://*.vscode-cdn.net"]
        exposedHeaders = ["*"]
        maxAgeSeconds  = 200
      }
    ]
    extendedZone = {
      enable = false
    }
  },
  {
    enable               = true
    region               = ""
    name                 = "aihpc1"           # Name must be globally unique (lowercase alphanumeric)
    type                 = "BlockBlobStorage" # https://learn.microsoft.com/azure/storage/common/storage-account-overview
    tier                 = "Premium"          # https://learn.microsoft.com/azure/storage/common/storage-account-overview#performance-tiers
    redundancy           = "LRS"              # https://learn.microsoft.com/azure/storage/common/storage-redundancy
    enableHttpsOnly      = true               # https://learn.microsoft.com/azure/storage/common/storage-require-secure-transfer
    enableBlobNfsV3      = true               # https://learn.microsoft.com/azure/storage/blobs/network-file-system-protocol-support
    enableLargeFileShare = false              # https://learn.microsoft.com/azure/storage/files/storage-how-to-create-file-share#advanced
    privateEndpointTypes = [ # https://learn.microsoft.com/azure/storage/common/storage-private-endpoints
      "blob"
    ]
    blobContainers = [ # https://learn.microsoft.com/azure/storage/blobs/storage-blobs-introduction
      {
        enable = true
        name   = "storage"
      }
    ]
    fileShares = [ # https://learn.microsoft.com/azure/storage/files/storage-files-introduction
    ]
    corsRules = [
    ]
    extendedZone = {
      enable = false
    }
  },
  {
    enable               = false
    region               = ""
    name                 = "aihpc2"      # Name must be globally unique (lowercase alphanumeric)
    type                 = "FileStorage" # https://learn.microsoft.com/azure/storage/common/storage-account-overview
    tier                 = "Premium"     # https://learn.microsoft.com/azure/storage/common/storage-account-overview#performance-tiers
    redundancy           = "LRS"         # https://learn.microsoft.com/azure/storage/common/storage-redundancy
    enableHttpsOnly      = true          # https://learn.microsoft.com/azure/storage/common/storage-require-secure-transfer
    enableBlobNfsV3      = false         # https://learn.microsoft.com/azure/storage/blobs/network-file-system-protocol-support
    enableLargeFileShare = true          # https://learn.microsoft.com/azure/storage/files/storage-how-to-create-file-share#advanced
    privateEndpointTypes = [ # https://learn.microsoft.com/azure/storage/common/storage-private-endpoints
      "file"
    ]
    blobContainers = [ # https://learn.microsoft.com/azure/storage/blobs/storage-blobs-introduction
    ]
    fileShares = [ # https://learn.microsoft.com/azure/storage/files/storage-files-introduction
      {
        enable         = false
        name           = "storage"
        sizeGB         = 5120
        accessTier     = "Premium"
        accessProtocol = "NFS"
      }
    ]
    corsRules = [
    ]
    extendedZone = {
      enable = false
    }
  }
]

#######################################################################################################
# NetApp Files (https://learn.microsoft.com/azure/azure-netapp-files/azure-netapp-files-introduction) #
#######################################################################################################

netAppFiles = {
  enable = true
  name   = "aihpc"
  kerberos = {
    enable = false
  }
  volumeDestruction = {
    prevent = true
  }
  capacityPools = [
    {
      enable  = true
      name    = "flex"
      sizeTiB = 1
      tpMiBps = 640
      coolAccess = {
        enable = true
        period = {
          days = 31
        }
        policy = {
          tiering   = "Auto"
          retrieval = "Default"
        }
      }
      volumes = [
        {
          enable      = true
          name        = "shared"
          path        = "shared"
          sizeGiB     = 512
          tpMiBps     = 640
          permissions = 777
          kerberos = {
            enable = false
          }
          largeVolume = {
            enable = false
          }
          vmWareSolution = {
            enable = false
          }
          replication = {
            enable    = false
            frequency = "daily"
            regions = [
              "CentralUS",
              # "EastUS",
              # "EastUS2"
            ]
          }
          network = {
            features = "Standard"
            protocols = [
              "NFSv3",
              # "NFSv4.1",
              # "CIFS"
            ]
          }
          exportPolicies = [
            {
              ruleIndex  = 1
              ownerMode  = "Restricted"
              readOnly   = false
              readWrite  = true
              rootAccess = true
              allowedClients = [
                "0.0.0.0/0"
              ]
            }
          ]
        }
      ]
    }
  ]
  backup = {
    enable = false
    name   = "aihpc"
    policy = {
      enable = true
      name   = "Default"
      retention = {
        daily   = 2
        weekly  = 1
        monthly = 1
      }
    }
  }
}

######################################################################################################
# Managed Lustre File System (https://learn.microsoft.com/azure/azure-managed-lustre/amlfs-overview) #
######################################################################################################

lustreFiles = {
  enable  = false
  name    = "aihpc"
  type    = "AMLFS-Durable-Premium-40" # https://learn.microsoft.com/azure/azure-managed-lustre/create-file-system-resource-manager#file-system-type-and-size-options
  sizeTiB = 48
  rootSquash = {
    enable  = false
    mode    = "RootOnly"
    userId  = 0
    groupId = 0
    trustedIps = [
    ]
  }
  blobStorage = {
    enable            = false
    accountName       = "aihpc1"
    resourceGroupName = "HPC.Storage"
    containerName = {
      file = "lustre-file"
      log  = "lustre-log"
    }
    fileImport = {
      prefix = "/"
    }
  }
  maintenanceWindow = {
    dayOfWeek    = "Sunday"
    utcStartTime = "00:00"
  }
  availabilityZone = {
    id = 1
  }
}

############################################################################
# Private DNS (https://learn.microsoft.com/azure/dns/private-dns-overview) #
############################################################################

dnsRecord = {
  name       = "storage"
  ttlSeconds = 300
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
  }
}

networkSecurityPerimeter = { # https://learn.microsoft.com/azure/private-link/network-security-perimeter-concepts
  name               = "aihpc"
  profileName        = "default"
  resourceGroupName  = "HPC.Network"
  resourceAccessMode = "Enforced"
}

virtualNetwork = { # https://learn.microsoft.com/azure/virtual-network/virtual-networks-overview
  name              = "HPC"
  subnetName        = "Storage"
  subnetNameANF     = "StorageANF"
  resourceGroupName = "HPC.Network.SouthCentralUS"
  extendedZone = {
    enable   = false
    name     = "LosAngeles"
    location = "WestUS"
  }
  privateDNS = {
    zoneName          = "azure.hpc"
    resourceGroupName = "HPC.Network"
  }
}

activeDirectory = { # https://learn.microsoft.com/windows-server/identity/ad-ds/get-started/virtual-dc/active-directory-domain-services-overview
  enable = false
  domain = {
    name = "azure.hpc"
  }
  machine = {
    name              = "WinAD"
    resourceGroupName = "HPC.AD"
    adminLogin = {
      userName     = ""
      userPassword = ""
    }
  }
}
