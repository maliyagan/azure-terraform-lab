# Statik Public IP (Standard SKU)
resource "azurerm_public_ip" "web" {
  name                = "pip-web-${local.name_prefix}"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = local.common_tags
}

# Sanal ag karti (NIC)
resource "azurerm_network_interface" "web" {
  name                = "nic-web-${local.name_prefix}"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  tags                = local.common_tags

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.web.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.web.id
  }
}

# Ubuntu 22.04 LTS Linux Sanal Makine
resource "azurerm_linux_virtual_machine" "web" {
  name                = "vm-web-${local.name_prefix}"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  size                = var.vm_size
  admin_username      = var.admin_username
  tags                = local.common_tags

  # Best practice: Parola ile SSH girisi kapali, sadece SSH key acik
  disable_password_authentication = true

  network_interface_ids = [
    azurerm_network_interface.web.id,
  ]

  admin_ssh_key {
    username   = var.admin_username
    public_key = trimspace(var.ssh_public_key)
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = "latest"
  }

  # Ilk acilista calisacak Linux kurulum betigi (VMware Customization Spec benzeri)
  custom_data = base64encode(file("${path.module}/scripts/cloud-init.sh"))
}
