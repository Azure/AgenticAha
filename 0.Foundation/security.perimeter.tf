###################################################################################################################
# Network Security Perimeter (https://learn.microsoft.com/azure/private-link/network-security-perimeter-concepts) #
###################################################################################################################

variable networkSecurityPerimeter {
  type = object({
    name = string
    profile = object({
      name = string
    })
  })
}

resource azurerm_network_security_perimeter main {
  name                = var.networkSecurityPerimeter.name
  location            = azurerm_resource_group.foundation.location
  resource_group_name = azurerm_resource_group.foundation.name
}

resource azurerm_network_security_perimeter_profile main {
  name                          = var.networkSecurityPerimeter.profile.name
  network_security_perimeter_id = azurerm_network_security_perimeter.main.id
}

resource azurerm_network_security_perimeter_access_rule main {
  name                                  = "MyClient"
  direction                             = "Inbound"
  network_security_perimeter_profile_id = azurerm_network_security_perimeter_profile.main.id
  address_prefixes = [
    "${jsondecode(data.http.client_address.response_body).ip}/32"
  ]
}

resource azurerm_network_security_perimeter_association key_vault {
  name                                  = "${azurerm_key_vault.main.name}-key-vault"
  resource_id                           = azurerm_key_vault.main.id
  network_security_perimeter_profile_id = azurerm_network_security_perimeter_profile.main.id
  access_mode                           = "Enforced"
}

resource azurerm_network_security_perimeter_association storage_account {
  name                                  = "${azurerm_storage_account.main.name}-storage-account"
  resource_id                           = azurerm_storage_account.main.id
  network_security_perimeter_profile_id = azurerm_network_security_perimeter_profile.main.id
  access_mode                           = "Enforced"
}

resource azurerm_network_security_perimeter_association log_analytics {
  name                                  = "${azurerm_log_analytics_workspace.main.name}-log-analytics"
  resource_id                           = azurerm_log_analytics_workspace.main.id
  network_security_perimeter_profile_id = azurerm_network_security_perimeter_profile.main.id
  access_mode                           = "Enforced"
}

# resource azurerm_network_security_perimeter_association app_insights {
#   name                                  = "${azurerm_application_insights.main.name}-app-insights"
#   resource_id                           = azurerm_application_insights.main.id
#   network_security_perimeter_profile_id = azurerm_network_security_perimeter_profile.main.id
#   access_mode                           = "Enforced"
# }
