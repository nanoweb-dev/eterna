<!-- <p align="center">
  <a href="../../README.md">EN</a> · PT · ES · DE · <strong>RU</strong> · CN · KO · JP
</p> -->

<p align="center">
  <img src="../../docs/assets/brand/logo-horizontal.svg" alt="ETERNA Logo" width="600">
</p>

<p align="center">
  <strong>ETERNA</strong> — Легковесная среда управления Linux для CLI и Web. Скорость терминала, мощь современного рабочего пространства.<br>
  <br>
  <em>Код, файлы, логи, сеть и безопасность. Git, Docker, K8s и базы данных.<br>Мгновенный доступ и полный контроль.</em>
</p>

<p align="center">
  <img src="https://img.shields.io/github/downloads/nanoweb-dev/eterna/total?style=flat&color=8B5CF6&label=downloads" alt="Downloads">
  <img src="https://img.shields.io/badge/telemetry-zero-10B981?style=flat" alt="Zero Telemetry">
</p>

---

<p align="center">
  <img src="../../docs/assets/screenshots/animated/tabs_2300ms.webp" alt="ETERNA Tabs Demo" width="800"><br>
  <br>
  <a href="../en/SHOWCASE.md">🔭 <strong>Галерея →</strong></a>
</p>


## 🌌 О проекте

Консольные инструменты Linux в едином структурированном пространстве. Точки входа:

- **Терминал (SSH)**: Строго внутри SSH, ноль лишних портов наружу.
- **Веб-панель (HTTPS)**: В браузере или как PWA — по публичному HTTPS или через SSH-туннель (без открытия портов).


## ⚡ Особенности

- **Современный стек**: Быстрые TUI-утилиты на Go, Rust и C — всё настроено и связано из коробки.
- **UX**: Клики мышью, скролл и вкладки — аналог графической ОС прямо в терминале или браузере.
- **Проверяемый движок**: Ядро, панели и интерактивные меню — чистый и прозрачный Bash.
- **[AI Protocol](../../docs/en/ai/AI_PROTOCOL.md)** *(опционально)*: Подключайте ИИ-агента по SSH для помощи в живом терминале (Read-Only, Guided, Admin).
- **Zero-Telemetry**: Ноль скрытых агентов, трекинга и фоновой сетевой активности.


## 💻 Системные требования

- **ОС:** Linux — Ubuntu/Debian *(в планах: Alma/Rocky/Fedora)*
- **Архитектура:** `x86_64` *(в планах: `ARM64`)*
- **Клиент:** Любой SSH-терминал · Chromium/Safari для PWA-режима
- **Дисплей:** От `1280x720` (16:9)


## 🚀 Установка

**Быстрая установка:**
```bash
curl -fsSL eterna.nanoweb.dev | bash
```

**Или напрямую:**
```bash
curl -fsSL https://github.com/nanoweb-dev/eterna/releases/latest/download/install.sh | bash
```

<p align="center">
  <img src="../../docs/assets/screenshots/init.webp" alt="Установка ETERNA" width="400">
</p>

🔗 **[Флаги установки](../en/FLAGS-INIT.md)** — автоматическое развёртывание и пресеты.  
🔒 **[Политика безопасности](../../SECURITY.md)** — SHA-256, PGP и модель угроз.

> 🔄 **Обновление:** `eterna update` — сохраняет настройки, сертификаты и заметки.

### Использование

```bash
eterna                 # Запуск CLI-сессии
eterna stop            # Отключить CLI-сессию

eterna web             # Запуск веб-панели (авторежим)
eterna web stop        # Остановить веб-панель
eterna web --local     # Запуск только на 127.0.0.1 (SSH-туннель / VPN)
eterna web --public    # Запуск только с SSL (HTTPS)
eterna web --insecure  # Запуск без SSL (для тестов)

eterna status          # Статус сервиса
eterna pw              # Показать пароль веб-панели
eterna pw reset        # Сгенерировать новый пароль
eterna cert status     # Статус SSL
eterna cert issue      # Выпуск сертификата Let's Encrypt

eterna restart         # Сброс интерфейса
eterna kill            # Завершить все сессии (CLI + Web)

eterna update          # Обновить ETERNA
eterna locale          # Сменить язык

eterna --version       # Версия
eterna --help          # Справка по командам
eterna --uninstall     # Удаление (soft/hard)
```


## 🏆 Технологии

ETERNA стоит на плечах гигантов: проект объединяет высокопроизводительные open-source инструменты на Go, Rust и C. Скорость и отзывчивость рабочего пространства — прямая заслуга авторов этих компонентов.

🔗 **[THIRD_PARTY_LICENSES.md](../../THIRD_PARTY_LICENSES.md)** — полный список утилит, репозиториев и лицензий.


## 💎 Поддержка

ETERNA создаётся и поддерживается одним разработчиком. Если проект экономит ваше время и упрощает работу с сервером — поддержите разработку.

- **USDT (TRON / TRC20):**  
  `TT8LPEeKrH9QhCWsScyjWNmgaBPpNSryds`
- **ETH / USDC / USDT (Ethereum, Base, Arbitrum, Polygon):**  
  `0xAe289e0f33B0FA01B4a5F6F16A56e2c39b52e605`
- **Bitcoin (BTC):**  
  `bc1qedlr4dc93xhpgknu73zwtvjprk69uuy4dl69lg`


## ⚖️ Лицензия

ETERNA поставляется на условиях [Source-Available лицензии](../../LICENSE.md).

- Проект бесплатен для личного и внутреннего корпоративного управления серверами.
- Коммерческое использование или дистрибуция (SaaS/MSP, платный хостинг, провижининг клиентам, платные курсы, предустановка в образы ОС и аппаратные устройства) требует коммерческой лицензии от правообладателя.

По вопросам коммерческих лицензий, партнёрства и образовательных программ: `nanoweb.dev@proton.me`

---

<!-- do not translate -->
<p align="center" translate="no">
  <em>Built for infinite midnight nodes 🌌</em>
</p>
