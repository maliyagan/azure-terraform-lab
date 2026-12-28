output "resource_group_name" {
  description = "Olusturulan Resource Group adi."
  value       = azurerm_resource_group.main.name
}

output "vnet_name" {
  description = "Olusturulan Virtual Network adi."
  value       = azurerm_virtual_network.main.name
}

output "vm_name" {
  description = "Olusturulan Linux VM adi."
  value       = azurerm_linux_virtual_machine.web.name
}

output "vm_private_ip" {
  description = "VM'in VNet icindeki ozel IP adresi."
  value       = azurerm_network_interface.web.private_ip_address
}

output "vm_public_ip" {
  description = "VM'in disaridan erisilen genel IP adresi."
  value       = azurerm_public_ip.web.ip_address
}

output "ssh_command" {
  description = "VM'e baglanmak icin hazir SSH komutu."
  value       = "ssh ${var.admin_username}@${azurerm_public_ip.web.ip_address}"
}

output "web_url" {
  description = "Uptime Kuma izleme panelinin adresi (Nginx reverse proxy uzerinden)."
  value       = "http://${azurerm_public_ip.web.ip_address}"
}
