locals {
  # Kurumsal AD/VMware isimlendirme standardinin Azure karsiligi
  name_prefix = "${var.project_name}-${var.environment}"

  # Tum kaynaklara otomatik uygulanacak ortak etiketler (maliyet ve envanter takibi icin)
  common_tags = {
    Project     = var.project_name
    Environment = var.environment
    Owner       = var.owner
    ManagedBy   = "Terraform"
  }
}
