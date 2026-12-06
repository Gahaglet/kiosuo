# Kiosuo

[![build](https://github.com/Gahaglet/kiosuo/actions/workflows/build.yml/badge.svg)](https://github.com/Gahaglet/kiosuo/actions/workflows/build.yml)

учебный помощник для iPhone, который живёт только на твоём телефоне.

Kiosuo — это журнал оценок, задачи, фокус-таймер, карточки и AI-помощник в одном приложении. Без школьного дневника, без облака и без аккаунта. Интерфейс — Material You 3: один seed-цвет собирает всю палитру, а одна кнопка убирает кастомный стиль и оставляет чистую системную вёрстку. У Kiosuo есть собственный аватар — розоволосая школьница с книгами и дипломом; она встречает в онбординге, живёт на главной и в профиле.

> цель: **iPhone 16, iOS 26.3.1**. сборка: unsigned IPA через GitHub Actions, установка через SideStore или Sideloadly со своим Apple ID.

---

## скриншоты

<p align="center">
  <img src="docs/screenshots/02-home.png" width="19%" />
  <img src="docs/screenshots/03-ai.png" width="19%" />
  <img src="docs/screenshots/04-grades.png" width="19%" />
  <img src="docs/screenshots/05-tasks.png" width="19%" />
  <img src="docs/screenshots/06-more.png" width="19%" />
</p>
<p align="center">
  <img src="docs/screenshots/01-onboarding.png" width="30%" />
  <img src="docs/screenshots/07-plain.png" width="30%" />
  <img src="docs/screenshots/08-dark.png" width="30%" />
</p>

> снято в iPhone 16 Simulator на iOS 26 через GitHub Actions. данные демонстрационные.

---

## что умеет

| раздел | что внутри |
| --- | --- |
| **Главная** | средний балл, серия дней, минуты фокуса, ближайшая домашка, график недели, совет дня |
| **AI** | стриминговый чат с OpenAI, демо-режим без ключа, готовые промпты, история чатов |
| **Оценки** | предметы с цветами и иконками, взвешенный средний, график динамики, симулятор «а что если», полноэкранный **VISUAL** |
| **Дела** | задачи с дедлайнами, приоритетами и предметами, фильтры, уведомления |
| **Ещё** | карточки с интервальным повторением, фокус-таймер, достижения, настройки, экспорт JSON |
| **Стиль** | Material You 3, 6 акцентов + свой цвет, светлая/тёмная/системная тема, кнопка «снять стиль» |

### Material You 3 и кнопка «снять стиль»

Палитра строится из одного seed-цвета: primary, secondary, tertiary, surface-контейнеры и error-цвета. Компоненты (`M3Card`, `M3Button`, `M3Chip`, `M3Backdrop`, `M3TabBar`) используют только токены палитры.

Кнопка **«снять стиль»** на главной (или тумблер в «Ещё» → «Настройки») переключает приложение в системный режим: остаются системные цвета и стандартные скругления, исчезают фоновые пятна, плавающий таб-бар и кастомные формы. Вернуть стиль можно той же кнопкой.

---

## установка

1. скачай `Kiosuo-unsigned.ipa` из [релизов](https://github.com/Gahaglet/kiosuo/releases/latest) или из вкладки **Actions**.
2. установи через **SideStore** / **Sideloadly** со своим Apple ID.
3. если iOS попросит — доверь профилю разработчика.
4. открой Kiosuo и пройди короткий онбординг.

приложение не требует App Group, платного сертификата или джейлбрейка. для обновления повтори установку поверх старой версии — локальные данные сохранятся.

### русская памятка

1. возьми готовый IPA из релиза или собери сам в Actions.
2. установи через SideStore/Impactor со своим Apple ID.
3. открой приложение и выбери предметы.
4. ключ OpenAI можно добавить сразу или позже — без него работает демо-режим.

---

## AI без облака

Kiosuo не содержит ключей и не отправляет данные на сторонние серверы, кроме OpenAI — и только когда ты сам отправил сообщение.

- ключ вводится в онбординге или в **AI → Настройки AI**;
- ключ хранится в **Keychain**, не в UserDefaults и не в репозитории;
- история чатов, оценки, задачи и карточки лежат в локальной базе SwiftData;
- без ключа включается демо-режим: локальные ответы на частые учебные запросы;
- модель можно выбрать: `gpt-4o-mini`, `gpt-4o`, `gpt-4.1-mini`, `gpt-5-mini`.

ключ OpenAI платный и выдаётся на [platform.openai.com](https://platform.openai.com/api-keys). лимиты и оплата — на стороне твоего аккаунта.

---

## сборка

нужен macOS с Xcode 26 и [XcodeGen](https://github.com/yonaskolb/XcodeGen):

```bash
brew install xcodegen
xcodegen generate
open Kiosuo.xcodeproj
```

или из терминала:

```bash
xcodebuild \
  -project Kiosuo.xcodeproj \
  -scheme Kiosuo \
  -configuration Release \
  -sdk iphoneos \
  -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  build
```

CI (`.github/workflows/build.yml`) на каждый push в `main` собирает unsigned IPA на `macos-26` и кладёт его в артефакты.

---

## данные и приватность

- всё хранится локально на iPhone: SwiftData + Keychain;
- нет аккаунта, аналитики, рекламы и облачной синхронизации;
- экспорт — JSON со всеми оценками, задачами, сессиями и карточками (вкладка «Ещё»);
- сброс к демо-данным — в настройках; ключ OpenAI и имя при этом остаются;
- уведомления запрашиваются только при создании задачи или в настройках.

Kiosuo не подключается к школьному дневнику и не выдаёт себя за официальное приложение школы.

---

## структура

```
Kiosuo/
  KiosuoApp.swift          точка входа, SwiftData-контейнер
  Theme/Theme.swift        палитра M3, компоненты, тосты, форматирование
  Models/                  Subject, Grade, StudyTask, Deck, Flashcard,
                           ChatThread, ChatMessage, StudySession, демо-данные
  Services/                OpenAI streaming, Keychain, уведомления
  Views/                   онбординг, 5 вкладок, журнал, VISUAL, фокус,
                           карточки, настройки, достижения
project.yml                XcodeGen-описание проекта
.github/workflows/         CI: сборка и упаковка IPA
```

---

## известные ограничения

- нет синхронизации между устройствами и веб-версии;
- AI зависит от внешнего API OpenAI и требует собственный ключ;
- уведомления работают, только если разрешены в iOS;
- приложение собрано как unsigned IPA: подпись и установка — через SideStore/Sideloadly;
- школьный дневник не поддерживается намеренно.

---

## лицензия

MIT. исходники — этот репозиторий.

OpenAI — отдельный сервис, не связанный с проектом. Material You — концепция дизайна Google; Kiosuo использует собственную SwiftUI-реализацию. иконка, аватар и тексты — авторские.
