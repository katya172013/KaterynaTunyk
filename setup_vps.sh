#!/bin/bash
# Запускати на VPS DigitalOcean від root.
# Заповни 5 рядків нижче перед запуском.

# === ЗАПОВНИ ЦІ 5 РЯДКІВ ===
TG_TOKEN="ВСТАВ_ТОКЕН_BOTFATHER"
ANTHROPIC_KEY="ВСТАВ_КЛЮЧ_ANTHROPIC"
GH_USER="katya172013"
GH_TOKEN="ВСТАВ_GITHUB_TOKEN"
REPO_NAME="KaterynaTunyk"
# === ДАЛІ НЕ ЗМІНЮЙ ===

set -e
apt update && apt install -y git python3 python3-pip python3-venv

cd /root
git clone "https://${GH_TOKEN}@github.com/${GH_USER}/${REPO_NAME}.git"
cd "/root/${REPO_NAME}"
git config user.name "auto-deploy"
git config user.email "deploy@server"

cat > .env <<EOF
TELEGRAM_BOT_TOKEN=${TG_TOKEN}
ANTHROPIC_API_KEY=${ANTHROPIC_KEY}
GITHUB_TOKEN=${GH_TOKEN}
GH_USER=${GH_USER}
REPO_NAME=${REPO_NAME}
EOF

python3 -m venv venv
./venv/bin/pip install -q -r requirements.txt

# Сервіс бота
cat > /etc/systemd/system/mybot.service <<EOF
[Unit]
Description=Telegram Bot on Claude
After=network.target

[Service]
Type=simple
WorkingDirectory=/root/${REPO_NAME}
ExecStart=/root/${REPO_NAME}/venv/bin/python /root/${REPO_NAME}/bot.py
Restart=always
RestartSec=5
EnvironmentFile=-/root/${REPO_NAME}/.env

[Install]
WantedBy=multi-user.target
EOF

# Автодеплой скрипт
cat > /root/autodeploy.sh <<EOF
#!/bin/bash
cd /root/${REPO_NAME} || exit 1
BEFORE=\$(git pull --quiet origin main 2>&1)
if echo "\$BEFORE" | grep -q "Already up to date"; then
    exit 0
fi
./venv/bin/pip install -q -r requirements.txt
systemctl restart mybot.service
EOF
chmod +x /root/autodeploy.sh

# Автодеплой таймер
cat > /etc/systemd/system/autodeploy.service <<'EOF'
[Unit]
Description=Auto deploy from GitHub
[Service]
Type=oneshot
ExecStart=/root/autodeploy.sh
EOF

cat > /etc/systemd/system/autodeploy.timer <<'EOF'
[Unit]
Description=Run autodeploy every minute
[Timer]
OnBootSec=1min
OnUnitActiveSec=1min
[Install]
WantedBy=timers.target
EOF

# Git Relay сервіс
cp /root/${REPO_NAME}/cmdrunner.service /etc/systemd/system/

systemctl daemon-reload
systemctl enable --now mybot.service
systemctl enable --now autodeploy.timer
systemctl enable --now cmdrunner.service

echo ""
echo "============================================="
echo "✅ ВСЕ ГОТОВО!"
echo "Відкрий Telegram, знайди свого бота, напиши /start"
echo "Далі працюй тільки через claude.ai"
echo "============================================="
