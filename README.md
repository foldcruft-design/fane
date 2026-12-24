# Impact: Missile Operations — Version 0.1

Трёхмерная аркадная игра на **Three.js / WebGL** с интерактивным 3D-ангаром, пятью оригинальными моделями снарядов, тремя картами, семью миссиями, песочницей, замедленным кинематографическим повтором и офлайн-сохранением прогресса.

## Локальный запуск

```bash
npm install
npm run dev
```

Приложение откроется на `http://localhost:3000`.

## Проверка и сборка

```bash
# Модульные тесты игровой физики и правил
npm test

# Проверка типов TypeScript
npm run lint

# Сборка продакшн веб-бандла в dist/
npm run build
```

## Автоматическая сборка на GitHub Actions

В репозитории настроены рабочие процессы:

- **`.github/workflows/build.yml`** — запускается при `push` / `pull_request` в `main`/`master` и вручную (`workflow_dispatch`):
  1. `build-web` — прогон unit-тестов, проверка TypeScript и сборка `dist/` (артефакт `web-dist`).
  2. `build-android` — упаковка веб-сборки через **Capacitor** в **ARM64 Android APK** (`arm64-v8a`, альбомная ориентация) и загрузка файла `impact-missile-ops-v0.1-arm64.apk` в артефакт `impact-missile-ops-arm64-apk`.
- **`.github/workflows/pages.yml`** — автоматическая публикация веб-версии на **GitHub Pages** (включите *Settings → Pages → Source: GitHub Actions*).
- **`.github/dependabot.yml`** — еженедельная проверка обновлений `npm` и GitHub Actions.

### Как скачать готовый APK

1. Откройте вкладку **Actions** в репозитории GitHub.
2. Выберите последний успешный запуск **Build Impact Missile Operations**.
3. В разделе **Artifacts** скачайте **`impact-missile-ops-arm64-apk`**.

## Локальная сборка Android APK (ARM64)

Требуются Node.js 22+, Java 21 (Temurin) и Android SDK:

```bash
npm install
npm run build
chmod +x scripts/prepare-android.sh
./scripts/prepare-android.sh
cd android && ./gradlew assembleDebug
```

Готовый APK появится по пути:

```text
android/app/build/outputs/apk/debug/app-debug.apk
```

## Структура проекта

- `src/game/data/catalog.ts` — модели, окраски, карты и миссии
- `src/game/systems/rules.ts` — физика полёта, рельеф, столкновения, очки и прогрессия
- `src/game/systems/rules.test.ts` — модульные тесты (`node:test`)
- `src/game/systems/models.ts` — процедурные 3D-модели, ангар, стартовая площадка и цели
- `src/game/systems/maps.ts` — генерация карт `Desert Range`, `Northern Facility`, `Island Complex`
- `src/game/systems/GameEngine.ts` — ядро Three.js, камеры, частицы и повтор
- `src/components/` — меню, 3D-ангар, HUD, песочница, настройки и статистика
- `.github/workflows/` — GitHub Actions (`build.yml`, `pages.yml`)
- `capacitor.config.json`, `scripts/prepare-android.sh` — упаковка ARM64 APK
