# OpenCode Mobile для Android 11 (API 30)

Патч-набор, который опускает `minSdk` Android-приложения OpenCode Mobile с 33 (Android 13) до 30 (Android 11), плюс CI, который собирает APK из upstream + патчей.

- Upstream: [anomalyco/opencode-mobile](https://github.com/anomalyco/opencode-mobile) (MIT)
- Зафиксированный коммит upstream: см. [`UPSTREAM_COMMIT`](UPSTREAM_COMMIT)

## Как это устроено

```
patches/                  git-патчи поверх upstream (git format-patch)
scripts/port.sh           клонирует upstream на UPSTREAM_COMMIT и накатывает патчи в .work/
.github/workflows/        сборка APK на GitHub Actions
UPSTREAM_COMMIT           коммит upstream, на который рассчитаны патчи
```

`port.sh` всегда собирает дерево заново из чистого upstream, поэтому результат воспроизводим: тот же коммит upstream + те же патчи = тот же исходник.

## Установка и обновления через Obtainium

Репозиторий для Obtainium: `https://github.com/meetmonday/opencode-android11`

1. Obtainium → **Add App** → вставить URL репозитория.
2. Obtainium берёт APK `opencode-android11.apk` из последнего GitHub Release.
3. Каждый push в `main` публикует релиз `v0.1.<N>` с подписанным APK, поэтому обновления приходят сами.

APK подписан постоянным ключом проекта, поэтому Obtainium-обновления ставятся поверх без переустановки. Debug-сборка для разработки имеет другой package id (`ai.opencode.mobilecode.debug`) и ставится рядом с release-приложением (`ai.opencode.mobilecode`).

## Локальная сборка

```bash
./scripts/port.sh
cd .work/opencode-mobile/android
./gradlew :app:assembleDebug
# APK: app/build/outputs/apk/debug/app-debug.apk
```

Нужны JDK 17 и Android SDK с `platforms;android-37.1` и `build-tools;37.0.0`.

Установка на устройство:

```bash
adb install -r .work/opencode-mobile/android/app/build/outputs/apk/debug/app-debug.apk
```

## CI

Workflow `.github/workflows/android.yml`:

- на каждый push/PR и вручную (`workflow_dispatch`) собирает debug-APK и прикладывает его артефактом (вручную можно передать `release=true`, чтобы собрать подписанный релиз);
- проверяет, что у собранного APK действительно `minSdkVersion=30`;
- на тег `v*` дополнительно создаёт GitHub Release с APK.

Workflow `.github/workflows/upstream-refresh.yml`:

- каждую неделю (понедельник, 04:00 UTC) и вручную проверяет свежий `dev` upstream;
- если upstream ушёл вперёд, перебазирует порт (`scripts/update-upstream.sh`), пересобирает APK и проверяет `minSdk`;
- только после успешной сборки коммитит обновлённые `UPSTREAM_COMMIT` и `patches/`, пушит в `main` и запускает подписанную release-сборку (`android.yml`, `release=true`), которая публикует новый релиз для Obtainium;
- если патч перестал накладываться или сборка упала, ничего не коммитится, а прогон падает (GitHub пришлёт уведомление).

Вручную: Actions → Weekly upstream refresh → Run workflow (можно указать другой ref upstream).

## Что изменено в порте

Патчи в `patches/` (каждый — отдельный коммит с описанием):

- `minSdk 33 → 30` в `build-logic`;
- версионные ветки для API, которых нет в Android 11: `RuntimeShader`/AGSL (статичные Canvas-fallback'и), `VibratorManager`, `VibrationAttributes`, `RoundedCorner`, `LocaleManager`, AppSearch, `OnBackInvokedDispatcher` (заменён на AndroidX `OnBackPressedDispatcher`), `UiModeManager.setApplicationNightMode`, `BitmapShader.filterMode`, `PackageInfoFlags`, `AudioManager.OnModeChangedListener`, `LocationRequest`, `Photo Picker`, `InputStream.readNBytes`, PiP-параметры, POST_NOTIFICATIONS, бэкап-правила.

## Известные ограничения

- Визуальные AGSL-эффекты (орб голоса, dot-scope, поле соединения, онбординг, catch-up) на Android 11 заменены упрощёнными статичными Canvas-вариантами.
- Диктовка на Android 11 использует классический `SpeechRecognizer` (on-device API появился в Android 13).
- Per-app language и системная динамическая тема недоступны до Android 13/12 — экраны показывают системные значения.
- Upstream не принимает внешние PR, поэтому это поддерживаемый отдельно форк/патч-набор.
