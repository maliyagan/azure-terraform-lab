# Çalışma Notları: Terraform, Linux, Network ve CI/CD Temelleri

Bu notlar, `azure-terraform-lab` projesindeki her parçanın **ne işe yaradığını** sade bir dille öğrenmek ve mülakatlara hazırlanmak için hazırlanmıştır.

---

## 1. Terraform'un Temel Komutları

| Komut | Ne Yapar? | Ne Zaman Kullanılır? |
| --- | --- | --- |
| `terraform fmt` | `.tf` dosyalarının girinti ve hizalamalarını düzeltir. (`-check` sadece kontrol eder.) | Her değişiklikten sonra |
| `terraform init` | Provider eklentilerini (`azurerm`) indirir ve çalışma dizinini hazırlar. | İlk kurulumda veya provider değiştiğinde |
| `terraform validate` | Sözdizimi ve kaynak argümanlarını buluta bağlanmadan doğrular. | CI'da ve `plan` öncesinde |
| `terraform plan` | Gerçekte hiçbir şey değiştirmeden *"ne eklenecek / değişecek / silinecek"* raporunu gösterir. | Her `apply` öncesinde mutlaka |
| `terraform apply` | Onaylanan değişiklikleri Azure üzerinde gerçekte uygular. | Planı inceledikten sonra |
| `terraform destroy` | Terraform'un yönettiği tüm kaynakları temiz bir şekilde siler. | Lab / test bittiğinde |

---

## 2. Mutlaka Bilmen Gereken 4 DevOps Kavramı

- **IaC (Infrastructure as Code):** Sunucu, ağ ve firewall kurulumlarını arayüzden tıklamak yerine kod dosyalarıyla tanımlama yaklaşımı.
- **Idempotency (Tekrarlanabilirlik):** `terraform apply` komutunu 1 kez de çalıştırsan 5 kez de çalıştırsan aynı sonucu üretir; gereksiz yere ikinci bir VM açmaz.
- **State (`terraform.tfstate`):** Terraform'un *"Azure'da şu an ne oluşturmuştum?"* bilgisini tuttuğu hafıza dosyasıdır. İçinde hassas bilgiler (IP, metadata, bazen sırlar) bulunabildiği için **asla GitHub'a yüklenmez**. Gerçek ekipler bu dosyayı şifreli **Remote Backend** (Azure Storage Account) içinde saklar.
- **Drift (Kayma):** Biri Azure Portal üzerinden elle bir NSG kuralı eklediğinde kod ile gerçek ortam birbirinden sapar. Bir sonraki `terraform plan` bu farkı yakalar.

---

## 3. Bu Projedeki Network Temelleri (Kısa Özet)

- **`10.10.0.0/16` (VNet):** Büyük özel ağ bloğu (~65.536 IP). Sadece iç ağdır, internetten doğrudan erişilemez.
- **`10.10.1.0/24` (Subnet):** VNet içindeki bir alt ağ dilimi (256 toplam IP; Azure 5 tanesini sistem amaçlı rezerve ettiği için 251 kullanılabilir IP).
- **`203.0.113.10/32` (`/32` CIDR):** Yalnızca **tek bir IP adresini** ifade eder. Firewall/NSG kuralında SSH için `/32` kullanmak *"en az yetki" (least privilege)* ilkesidir.
- **NSG Priority (Öncelik):** Küçük sayı önce işlenir. Bu projede `100` (SSH) ve `110` (HTTP) kuralları vardır; bunlara uymayan tüm gelen trafik Azure'un varsayılan `DenyAllInBound` kuralıyla engellenir.

---

## 4. `scripts/cloud-init.sh` İçindeki Linux, Docker ve Reverse Proxy Mantığı

Windows/PowerShell/VMware dünyasından gelirken bu kavramları bilmek harika bir temel sağlar:

- `#!/bin/bash` → Bu dosyanın Bash kabuğuyla çalıştırılacağını söyler (`.ps1` gibi düşün).
- `set -euo pipefail` → Bir hata olursa betiği hemen durdurur (PowerShell'deki `$ErrorActionPreference = 'Stop'` karşılığı).
- `apt-get install -y docker.io nginx` → Ubuntu'nun paket deposundan Docker ve Nginx kurar (`winget` gibi).
- **VM vs Docker Container:** VMware'de her uygulama için ayrı bir işletim sistemi (VM) kurarken, **Docker** tek bir Linux çekirdeği üzerinde hafif ve izole **container** çalıştırır. **Uptime Kuma** burada bir container olarak saniyeler içinde açılır.
- **Docker Volume (`uptime-kuma`):** Container silinse veya güncellense bile izleme geçmişinin ve ayarlarının kaybolmaması için verileri kalıcı alanda tutar.
- **Reverse Proxy (Nginx `:80` → `127.0.0.1:3001`):** Uptime Kuma'nın gerçek portu (`3001`) internete kapalıdır; yalnızca sunucu içinden erişilir. Kullanıcı `http://SUNUCU_IP` adresine (port `80`) geldiğinde Nginx isteği güvenli şekilde içerideki Uptime Kuma'ya aktarır (WebSocket başlıklarıyla).
- `nginx -t` → Nginx ayar dosyasında sözdizimi hatası olup olmadığını servisi yeniden başlatmadan önce test eder.

---

## 5. GitHub Actions CI İş Akışı Ne Yapıyor?

`.github/workflows/terraform-ci.yml` dosyası her `main` dalına `push` yaptığında veya Pull Request açtığında GitHub'ın kendi geçici bir **Ubuntu Linux** makinesini ayağa kaldırır ve:
1. Repoyu çeker (`actions/checkout@v4`).
2. Terraform `1.9.8` sürümünü kurar.
3. Dosya formatını (`fmt -check`), başlatmayı (`init -backend=false`) ve sözdizimini (`validate`) test eder.

Kırmızı hata görürsen bozuk bir kodun ana dala girmesini otomatik engellemiş olursun — işte **CI (Continuous Integration)** tam olarak budur!

---

## 6. Bir Sonraki Öğrenme Adımları

Bu projeyi anladıktan sonra sırayla ekleyebileceğin gerçekçi geliştirmeler:
1. **Remote State:** `terraform.tfstate` dosyasını Azure Storage Account içine taşımak.
2. **Güvenlik Taraması:** CI iş akışına **Trivy** ekleyerek hatalı/açık firewall kurallarını otomatik raporlamak.
3. **Gerçek CD (Azure OIDC):** GitHub Actions'a şifre (client secret) koymadan Federated Identity (OIDC) ile otomatik `terraform plan` çalıştırmak.
4. **Modül Yapısı:** Ağ ve VM tanımlarını yeniden kullanılabilir `modules/network` ve `modules/linux-vm` klasörlerine ayırmak.
5. **Konfigürasyon Yönetimi:** `cloud-init` yerine **Ansible** ile sunucu yapılandırması yapmak.
