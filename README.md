# Azure + Terraform + GitHub Actions Lab (Sistem Uzmanından Cloud/DevOps'a)

[![Terraform CI](https://github.com/maliyagan/azure-terraform-lab/actions/workflows/terraform-ci.yml/badge.svg)](https://github.com/maliyagan/azure-terraform-lab/actions/workflows/terraform-ci.yml)

Bu repo, **Windows / Active Directory / VMware** geçmişine sahip bir sistem uzmanının **Azure, Linux, Docker, Terraform (IaC)** ve **GitHub Actions (CI/CD)** temellerini uygulamalı olarak öğrenmesi ve portföyünde gösterebilmesi için hazırlanmış sade, gerçekçi ve güvenlik odaklı bir başlangıç projesidir.

> **Önemli Not:** Bu projeyi **para harcamadan** ve **Azure hesabı olmadan** da kullanabilirsin. GitHub Actions iş akışı (`terraform fmt`, `init -backend=false`, `validate`) her `push` işleminde bulut kaynağını oluşturmadan kodu otomatik doğrular.

---

## Mimari Diyagram

```mermaid
flowchart LR
    Dev["Gelistirici / GitHub Push"] --> GHA["GitHub Actions CI<br/>(fmt + init + validate)"]
    GHA -. "Istege bagli CD<br/>(terraform apply)" .-> RG["Resource Group<br/>rg-syslab-dev"]
    subgraph RG["Azure Resource Group (rg-syslab-dev)"]
        subgraph VNet["Virtual Network (10.10.0.0/16)"]
            subgraph Subnet["Subnet (10.10.1.0/24)"]
                NSG["NSG<br/>Allow SSH (Tek IP)<br/>Allow HTTP (80)"]
                NIC["NIC<br/>(Private IP)"]
                VM["Ubuntu 22.04 VM (Standard_B1s)<br/>Nginx Reverse Proxy (:80)<br/>→ Docker: Uptime Kuma (:3001)"]
            end
        end
        PIP["Public IP<br/>(Static, Standard)"]
    end
    PIP --> NIC
    NSG --- Subnet
    NIC --> VM
```

---

## VMware / Windows / AD → Azure Eşleştirme Tablosu

Daha önce bildiğin kavramların bu projedeki karşılıkları:

| Bildiğin Yapı (On-Prem) | Azure / DevOps Karşılığı | Bu Repodaki Dosya |
| --- | --- | --- |
| vCenter Folder / Resource Pool | Resource Group (`rg-*`) | `network.tf` |
| vSwitch / İzole Ağ Bloğu | Virtual Network (`vnet-*`) | `network.tf` |
| VLAN / Port Group | Subnet (`snet-*`) | `network.tf` |
| Firewall / ACL Kuralları | Network Security Group (`nsg-*`) | `network.tf` |
| Sanal Ağ Kartı (vNIC) | Network Interface (`nic-*`) | `compute.tf` |
| VM Template + Customization Spec | Ubuntu Image + `cloud-init.sh` | `compute.tf`, `scripts/` |
| PowerCLI / Manuel Kurulum | Terraform (Infrastructure as Code) | `*.tf` |
| Manuel Kontrol / Doküman Testi | GitHub Actions CI | `.github/workflows/terraform-ci.yml` |
| AD/Sunucu İsimlendirme & Envanter | `locals.tf` + Ortak `tags` | `locals.tf` |

---

## Dosya Yapısı

```text
azure-terraform-lab/
├── .github/workflows/
│   └── terraform-ci.yml      # GitHub Actions CI (otomatik format ve doğrulama)
├── scripts/
│   └── cloud-init.sh         # Ubuntu ilk açılışta Docker + Uptime Kuma + Nginx reverse proxy kurulumu
├── .gitignore                # State ve gizli değişken dosyalarını Git dışında tutar
├── versions.tf               # Terraform ve azurerm provider sürümleri
├── variables.tf              # Parametreler ve doğrulama (validation) kuralları
├── locals.tf                 # İsimlendirme standardı ve ortak etiketler (tags)
├── network.tf                # Resource Group, VNet, Subnet, NSG ve kurallar
├── compute.tf                # Public IP, NIC ve Ubuntu 22.04 LTS VM
├── outputs.tf                # Kurulum sonrası IP, SSH komutu ve URL çıktıları
├── terraform.tfvars.example  # Örnek değişken dosyası (sır içermez)
├── LEARNING-NOTES.md         # Adım adım Terraform, Linux ve Network çalışma notları
└── README.md                 # Bu dosya
```

---

## Güvenlik ve Maliyet Tasarımı

- **Parolasız SSH:** VM üzerinde parola ile giriş kapalıdır (`disable_password_authentication = true`); sadece SSH anahtarı (`ed25519`/`rsa`) kabul edilir.
- **Kısıtlı SSH Erişimi:** `allowed_ssh_cidr` değişkeni sayesinde `22` numaralı port internete açık bırakılmaz; yalnızca belirlediğin `/32` IP adresine izin verilir.
- **Reverse Proxy ile Port Gizleme:** Uptime Kuma Docker container'ı yalnızca `127.0.0.1:3001` üzerinde çalışır; `3001` portu internete açılmaz. Dış trafik yalnızca TCP `80` üzerinden **Nginx reverse proxy** ile içeri alınır.
- **Kalıcı Veri (Docker Volume):** `uptime-kuma` volume'ü sayesinde container yeniden başlatılsa bile izleme kayıtları kaybolmaz.
- **Subnet Seviyesinde NSG:** Kurallar tek tek ağ kartına değil doğrudan subnet'e bağlanmıştır.
- **Gizli Bilgi Koruması:** `*.tfstate` ve gerçek `terraform.tfvars` dosyaları `.gitignore` ile korunur; Git'e yalnızca `terraform.tfvars.example` eklenir.
- **Düşük Maliyet:** Lab için `Standard_B1s` boyutu ve `Standard_LRS` disk seçilmiştir. Deneme bittikten sonra `terraform destroy` çalıştırarak tüm kaynakları tek seferde silip maliyeti sıfırlayabilirsin.

---

## Hızlı Başlangıç

### Seçenek A: Azure Hesabı Olmadan (Önerilen İlk Adım)

1. Bu klasörü yeni bir GitHub reposuna yükle (push).
2. GitHub'da **Actions** sekmesine gir.
3. `Terraform CI` iş akışının otomatik çalışıp şu 3 adımı yeşil geçmesini izle:
   - `terraform fmt -check -recursive`
   - `terraform init -backend=false`
   - `terraform validate`

Yerel bilgisayarında denemek istersen gerekli araçları Windows PowerShell üzerinden kurabilirsin:

```powershell
winget install --id Git.Git -e
winget install --id Hashicorp.Terraform -e
winget install --id Microsoft.AzureCLI -e
```

Kurulumdan sonra (yeni bir PowerShell penceresi açarak):

```powershell
terraform fmt -check -recursive
terraform init -backend=false
terraform validate
```

### Seçenek B: Gerçek Azure Hesabında Çalıştırma (Ücretli / Ücretsiz Kredi)

```powershell
# 1. Azure'a giriş yap ve doğru aboneliği seç
az login
az account show

# 2. SSH anahtarı oluştur (yoksa)
ssh-keygen -t ed25519 -C "azure-lab"

# 3. Örnek değişken dosyasını kopyala ve kendi IP + public key değerlerini gir
Copy-Item terraform.tfvars.example terraform.tfvars

# 4. Başlat, planı incele ve uygula
terraform init
terraform plan -out=tfplan
terraform apply tfplan

# 5. Çıktıları gör (SSH komutu ve Nginx URL'si)
terraform output

# 6. İŞİN BİTİNCE MALİYET OLUŞMAMASI İÇİN MUTLAKA SİL
terraform destroy
```

---

## Mülakatta Bu Projeyi Nasıl Anlatabilirsin?

- *"Windows/AD/VMware altyapı tecrübemi Azure ve DevOps tarafına taşımak için Terraform ile tekrarlanabilir (idempotent) bir ağ ve Linux VM ortamı kurdum."*
- *"VNet, Subnet, NSG ve ortak tag standartlarıyla manuel kurulum hatalarını ortadan kaldırdım; SSH erişimini parola kapatıp tek IP CIDR ve SSH anahtarıyla kısıtladım."*
- *"Linux tarafında `cloud-init` kullanarak **Docker** üzerinde **Uptime Kuma** izleme panelini otomatik ayağa kaldırdım; `3001` portunu dışarıya kapatıp **Nginx reverse proxy** (WebSocket destekli) arkasından yayınladım."*
- *"GitHub Actions üzerinde her push/PR için `fmt`, `init` ve `validate` kontrolleri çalışan bir CI hattı kurdum."*
- *"Bir sonraki adım olarak remote state (Azure Storage), OIDC tabanlı şifresiz CD (plan/apply) ve güvenlik taraması (Trivy) eklemeyi planlıyorum."*
