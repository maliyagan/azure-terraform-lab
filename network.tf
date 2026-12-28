# Resource Group: Tum ilgili kaynaklari bir arada tutan mantiksal klasor (vCenter Folder gibi)
resource "azurerm_resource_group" "main" {
  name     = "rg-${local.name_prefix}"
  location = var.location
  tags     = local.common_tags
}

# Virtual Network (VNet): Azure icindeki ozel sanal ag (vSwitch / izole ag blogu gibi)
resource "azurerm_virtual_network" "main" {
  name                = "vnet-${local.name_prefix}"
  address_space       = var.vnet_address_space
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  tags                = local.common_tags
}

# Subnet: VNet icindeki alt ag segmenti (VLAN / Port Group gibi)
resource "azurerm_subnet" "web" {
  name                 = "snet-web-${local.name_prefix}"
  resource_group_name  = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes     = var.subnet_address_prefixes
}

# Network Security Group (NSG): Katman 4 guvenlik duvari kurallari (ACL / Firewall gibi)
resource "azurerm_network_security_group" "web" {
  name                = "nsg-web-${local.name_prefix}"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  tags                = local.common_tags
}

# Sadece izin verilen IP'den SSH (TCP 22) girisine izin ver
resource "azurerm_network_security_rule" "allow_ssh" {
  name                        = "Allow-SSH-From-Admin"
  priority                    = 100
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "22"
  source_address_prefix       = var.allowed_ssh_cidr
  destination_address_prefix  = "*"
  resource_group_name         = azurerm_resource_group.main.name
  network_security_group_name = azurerm_network_security_group.web.name
}

# Uptime Kuma web arayuzu icin HTTP (TCP 80) girisine izin ver
# Not: Docker container'in 3001 portu yalnizca localhost'ta dinler ve Nginx uzerinden sunulur (least privilege)
resource "azurerm_network_security_rule" "allow_http" {
  name                        = "Allow-HTTP-Inbound"
  priority                    = 110
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "80"
  source_address_prefix       = "*"
  destination_address_prefix  = "*"
  resource_group_name         = azurerm_resource_group.main.name
  network_security_group_name = azurerm_network_security_group.web.name
}

# NSG'yi tek tek NIC yerine Subnet seviyesine baglamak yonetimi kolaylastirir (best practice)
resource "azurerm_subnet_network_security_group_association" "web" {
  subnet_id                 = azurerm_subnet.web.id
  network_security_group_id = azurerm_network_security_group.web.id
}
