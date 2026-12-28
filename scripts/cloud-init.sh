#!/bin/bash
set -euo pipefail

# Paket listesini guncelle; Docker ve Nginx kur
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y docker.io nginx

# Docker servisini aktif et ve yonetici kullaniciyi docker grubuna ekle
systemctl enable --now docker
if id "azureuser" &>/dev/null; then
  usermod -aG docker azureuser
fi

# Verilerin container yeniden basladiginda kaybolmamasi icin kalici volume olustur
docker volume create uptime-kuma

# Uptime Kuma'yi yalnizca localhost (127.0.0.1:3001) uzerinde baslat
# Guvenlik: 3001 portu internete dogrudan acilmaz, Nginx reverse proxy arkasinda calisir
docker rm -f uptime-kuma >/dev/null 2>&1 || true
docker run -d \
  --restart=always \
  -p 127.0.0.1:3001:3001 \
  -v uptime-kuma:/app/data \
  --name uptime-kuma \
  louislam/uptime-kuma:1

# Nginx reverse proxy ayari (HTTP 80 -> 127.0.0.1:3001, WebSocket destekli)
# Tek tirnakli 'EOF' kullanilir ki Nginx'in $host vb. degiskenlerini bash bozmasin
cat <<'EOF' > /etc/nginx/sites-available/uptime-kuma
server {
    listen 80 default_server;
    listen [::]:80 default_server;
    server_name _;

    location / {
        proxy_pass http://127.0.0.1:3001;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
EOF

rm -f /etc/nginx/sites-enabled/default
ln -sf /etc/nginx/sites-available/uptime-kuma /etc/nginx/sites-enabled/uptime-kuma

# Nginx konfigurasyonunu dogrula ve servisi yeniden baslat
nginx -t
systemctl enable nginx
systemctl restart nginx
