#!/bin/bash
set -euo pipefail

# Paket listesini guncelle ve Nginx web sunucusunu kur
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y nginx

# Sunucu adini degiskene al ve basit bir durum sayfasi olustur
HOSTNAME_VAL="$(hostname)"
DEPLOY_TIME="$(date -u '+%Y-%m-%d %H:%M UTC')"

cat <<EOF > /var/www/html/index.html
<!DOCTYPE html>
<html lang="tr">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>Azure Terraform Lab</title>
  <style>
    body { font-family: system-ui, sans-serif; background: #0f172a; color: #e2e8f0; display: grid; place-items: center; min-height: 100vh; margin: 0; }
    .card { background: #1e293b; border: 1px solid #334155; border-radius: 12px; padding: 2rem 2.5rem; max-width: 520px; }
    h1 { color: #38bdf8; margin-top: 0; }
    code { background: #0f172a; padding: 0.2rem 0.45rem; border-radius: 6px; color: #a5f3fc; }
  </style>
</head>
<body>
  <div class="card">
    <h1>Azure Terraform Lab Calisiyor</h1>
    <p>Bu Ubuntu sunucusu ve Nginx servisi <strong>Terraform</strong> ve <strong>cloud-init</strong> kullanilarak otomatik kuruldu.</p>
    <p>Hostname: <code>${HOSTNAME_VAL}</code></p>
    <p>Kurulum (UTC): <code>${DEPLOY_TIME}</code></p>
  </div>
</body>
</html>
EOF

# Servisi aktif et ve baslat
systemctl enable nginx
systemctl restart nginx
