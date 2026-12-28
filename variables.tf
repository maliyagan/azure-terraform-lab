variable "project_name" {
  description = "Kaynak isimlerinde kullanilacak kisa proje adi (kucuk harf ve tire)."
  type        = string
  default     = "syslab"

  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.project_name))
    error_message = "project_name yalnizca kucuk harf, rakam ve tire icerebilir."
  }
}

variable "environment" {
  description = "Ortam adi (dev, test veya prod)."
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "test", "prod"], var.environment)
    error_message = "environment degeri dev, test veya prod olmalidir."
  }
}

variable "location" {
  description = "Azure bolgesi (orn. westeurope, northeurope, germanywestcentral)."
  type        = string
  default     = "westeurope"
}

variable "owner" {
  description = "Kaynak sahibi etiketi (tag) icin isim veya ekip adi."
  type        = string
  default     = "sysadmin-lab"
}

variable "vnet_address_space" {
  description = "Virtual Network (VNet) CIDR adresi. VMware ortamindaki genis ag blogu gibi dusunebilirsin."
  type        = list(string)
  default     = ["10.10.0.0/16"]
}

variable "subnet_address_prefixes" {
  description = "Web/uygulama alt agi (Subnet) CIDR blogu."
  type        = list(string)
  default     = ["10.10.1.0/24"]
}

variable "allowed_ssh_cidr" {
  description = "SSH (TCP 22) erisimine izin verilecek kaynak IP/CIDR. Guvenlik icin sadece kendi IP adresini /32 olarak gir."
  type        = string

  validation {
    condition     = can(cidrhost(var.allowed_ssh_cidr, 0))
    error_message = "allowed_ssh_cidr gecerli bir CIDR formatinda olmalidir (orn. 203.0.113.10/32)."
  }
}

variable "vm_size" {
  description = "Azure VM boyutu. Standard_B1s lab ve ogrenme icin en dusuk maliyetli seceneklerden biridir."
  type        = string
  default     = "Standard_B1s"
}

variable "admin_username" {
  description = "Linux VM yonetici kullanici adi."
  type        = string
  default     = "azureuser"
}

variable "ssh_public_key" {
  description = "VM'e sifre olmadan guvenli baglanmak icin SSH acik anahtari (id_ed25519.pub icerigi)."
  type        = string

  validation {
    condition     = startswith(trimspace(var.ssh_public_key), "ssh-")
    error_message = "ssh_public_key gecerli bir SSH public key ile baslamalidir (orn. ssh-ed25519 veya ssh-rsa)."
  }
}
