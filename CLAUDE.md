# Telegram-бот на Claude

Головний файл — bot.py. Залежності — requirements.txt.

## Сервер
Бот працює на VPS DigitalOcean.
- Шлях: /root/KaterynaTunyk
- Сервіс: mybot.service (systemd)
- Автодеплой: /root/autodeploy.sh запускається щохвилини,
  робить git pull і перезапускає сервіс при змінах.

## Git Relay
Механізм дистанційного керування сервером через GitHub.
- `cmd_runner.py` — скрипт, що раз на 5 секунд читає `cmds/pending.json`
- Формат команди: `{"id":"унікальний-id","cmd":"shell команда"}`
- Результат зберігається у `cmds/result.json`
- Сервіс: cmdrunner.service (systemd)

## Workflow
Усе через GitHub: коміт у main → за хвилину сервер оновиться.
Руками до сервера не лізьмо.

## Користувач
Говорить українською, не програміст — пояснювати простими словами.
