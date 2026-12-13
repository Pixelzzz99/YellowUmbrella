# Тихий час — демо (вертикальный срез)

2D point&click психологический хоррор про мизофонию. Godot 4.7.

- Запуск: открыть проект в Godot и нажать F5, либо `godot --path .`
- Тесты логики и сценария: `godot --headless --path . -s res://tests/run_tests.gd`
- Сквозной прогон демо: `godot --headless --path . -s res://tests/smoke.gd` (с `-- meltdown` — путь со Срывом)
- Проверка реальным вводом мыши и клавиатуры (откроется окно): `godot --path . -s res://tests/interactive.gd`
- Подготовка арта: `godot --headless --path . -s res://tools/prepare_assets.gd`
- Сборка (нужны шаблоны экспорта 4.7.2): `godot --headless --path . --export-release "macOS" build/macos/TikhiyChas.app` и `--export-release "Windows" build/windows/TikhiyChas.exe`

Документы:
- Дизайн: `docs/superpowers/specs/2026-11-27-tikhiy-chas-demo-design.md`
- ТЗ на ассеты и формат сценария: `docs/assets-spec.md`
- Что сгенерировать (промпты для ChatGPT): `docs/art-to-generate.md`
- Партия 2 (что переделать и догенерировать): `docs/art-prompts-2.md`
- Анимации — пошаговая инструкция: `docs/animations.md`

## Структура

| Папка | Что внутри |
|---|---|
| `core/` | Автозагрузки: Settings, GameState, AudioDirector, Meltdown, DialogueManager, SceneRouter, Overlay, VCursor. Чистая логика: MeltdownModel, SubtitleFilter, DialogueRunner. Synth (звуки-заглушки), AssetLoader |
| `components/` | Персонажи, хотспоты, источники триггеров, мизокинезия, ширма-зонт |
| `scenes/` | Меню, кухня, комната, двор, финал |
| `ui/`, `fx/` | HUD, диалоги, пауза, шейдер Изнанки |
| `minigames/` | «Голосовое» |
| `data/` | Сценарий (JSON) |
| `assets/` | Готовый арт (генерируется из `Files/`) |
