# «Тихий час» — что сгенерировать (ChatGPT)

Чек-лист арта для демо. Для каждого пункта указано имя файла, требования и готовый промпт.
Промпты на английском: генератор картинок понимает их точнее. Пояснения на русском.

Готовые картинки кладите в `Files/` (персонажей — в `Files/persons/`) с указанными именами.
Нарезку, вырезку фона и выравнивание я сделаю сам через `tools/prepare_assets.gd`.

---

## 0. Как добиться единого стиля

1. **Каждый новый чат начинайте с референсов.** Прикрепите:
   - `Files/BG02_kitchen.png.png` — для фонов;
   - `Files/persons/CH01_mira_ref.png` — для персонажей.

   Напишите: *«Use these images as the style reference for everything in this chat»*.
2. **Добавляйте в конец каждого промпта общий блок стиля:**

> **STYLE:** hand-painted watercolor and ink illustration on textured paper, muted desaturated palette (ochre, dusty teal, faded rose, grey-brown), visible paper grain, soft uneven ink outlines, melancholic quiet mood, post-Soviet 1990s–2000s atmosphere, slightly naive storybook proportions, psychological-horror undertone in the spirit of Sally Face and Fran Bow but painterly. No text, no letters, no watermark, no signature.

3. **Персонажей просите на прозрачном фоне:** *«transparent background, PNG»*.
   - Если не получится — подойдёт ровный светло-серый бумажный фон, как у референса Миры.
   - Без теней на полу, без рамок.
4. **Изнанку генерируйте только редактированием обычного фона.** Загрузите готовый фон и попросите изменить его, **не сдвигая композицию**. Изнанка должна совпадать с обычным фоном пиксель в пиксель: в игре она плавно проявляется поверх.

---

## 1. Что уже есть (генерировать не нужно)

| Что | Файл |
|---|---|
| Кухня + Изнанка кухни | `BG02_kitchen.png.png`, `BG02_kitchen_underside.png` |
| Мира — референс, ходьба (6 кадров) | `CH01_mira_ref.png`, `mira_walk.png` |
| Мира — 14 эмоций: neutral, angry, disgust, panic, smile_soft, exhausted, smile, rage, sulky, sad, crying, numb, panic_closeup, relief | `Mira_emotions.png`, `mira_emotions_2.png`, `emotions.png` |

Все эмоции Миры, которые использует сценарий, уже покрыты.

---

## 2. Фоны — приоритет №1

### Общие требования
- **Пропорции не уже 16:9.** Фон масштабируется до высоты 1080, а экран шириной 1920. Если фон уже (например, 3:2), по бокам будут чёрные поля.
- ChatGPT обычно отдаёт максимум 3:2 (1536×1024). Тогда попросите *«extend the image to the left and right, keep everything else identical»*, пока не получится нужная ширина.
- **Пол — нижние 15–20% кадра.** Там ходит Мира, поэтому пол должен быть пустым: без предметов и людей.
- **Людей на фоне быть не должно.** Персонажи — отдельные спрайты.
- Ракурс как у кухни: фронтально, стена параллельно экрану, камера на уровне глаз.

### 2.1 Комната Миры — `Files/BG03_room.png`
- **Пропорции:** 16:9 (одна комната, без скролла). Например, 1920×1080 или 2560×1440.
- **Предметы слева направо** (по ним ставятся кликабельные зоны):
  1. облезлая стена у левого края;
  2. кровать с подушкой и смятым одеялом (левая треть, низ);
  3. над кроватью плакат музыкальной группы — абстрактный, без читаемого текста;
  4. окно во двор по центру: вечер, фонарь, панельки;
  5. письменный стол с тумбой и выдвижным ящиком (правая треть);
  6. на столе лежит телефон экраном вверх;
  7. у правого края дверь;
  8. между столом и дверью на стене пустой крючок. Жёлтый зонт игра рисует сама, его забирают.

> **Prompt:** Wide 16:9 interior background for a 2D point-and-click game: a small teenage girl's bedroom in an old Soviet-era apartment, evening. Frontal flat view, back wall parallel to the camera, eye-level. From left to right: peeling wallpaper on the far-left wall, a narrow bed with a pillow and crumpled blanket against the left wall, a faded band poster (abstract, no readable text) above the bed, a window in the centre showing a dusky courtyard with a street lamp and panel buildings, a worn wooden desk with a drawer cabinet on the right side with a smartphone lying on it, an empty wall hook to the right of the desk, and a wooden door at the far right. Cassette tapes and headphones scattered on the desk, a dim desk lamp as the warm light source. The bottom 18% of the image is an empty worn linoleum floor with no objects. No people. + STYLE

### 2.2 Комната — Изнанка — `Files/BG03_room_underside.png`
Загрузите готовый `BG03_room.png` в тот же чат.

> **Prompt:** Edit this exact image. Keep the composition, perspective, every object position and the image size absolutely identical — only change the surface. Turn it into a nightmare "underside" version: wallpaper peeling into wet flesh-like strips, the poster's figures with gaping mouths, the window showing a red-black sky, dark stains spreading from the wall shared with the neighbours, cables like veins, the drawer slightly open with darkness inside. Palette shifts to dark rust red, bruise purple and black, still watercolor on paper. No text.

### 2.3 Двор — `Files/BG04_yard.png`
- **Пропорции:** панорама примерно 2.2:1 (например, 2400×1080 или 2172×987). Двор шире экрана, камера скроллит за Мирой.
- **Объекты слева направо:**
  1. угол пятиэтажки с подъездом и козырьком; одно окно горит тёплым светом (левые ~20%);
  2. лавочка у подъезда;
  3. фонарь — высокий, тонкий, свет тусклый;
  4. ряд из трёх металлических гаражей:
     - левый серый;
     - **средний жёлтый, облезлый** — самый важный объект;
     - правый серый;
  5. у ворот жёлтого гаража, на земле, маленький блик (будущая зажигалка). Можно не рисовать: игра добавит блик сама.
- **Даня стоит перед левым гаражом.** Самого Даню на фоне не рисовать.

> **Prompt:** Wide panoramic background (about 2.2:1) for a 2D point-and-click game: a gloomy post-Soviet apartment courtyard at late evening, frontal flat view, eye-level. From left to right: the corner of a five-storey panel building with an entrance door under a small concrete canopy (one window lit warm yellow), a worn wooden bench near the entrance, a tall thin street lamp giving weak light, then a row of three metal garages — left one grey, middle one painted faded peeling yellow, right one grey — with puddles and weeds in front. Wet asphalt, bare trees, drizzle haze. The bottom 18% is an empty cracked asphalt ground with no objects. No people. + STYLE

### 2.4 Двор — Изнанка — `Files/BG04_yard_underside.png`
> **Prompt:** Edit this exact image. Keep composition, perspective, object positions and size absolutely identical. Turn it into a nightmare "underside" version: the building's windows become dark staring eye-sockets, the lamp light turns sickly red, garage doors bulge like breathing chests, the yellow garage is stained with dark drips, puddles reflect a red sky, the trees twist like hands. Dark rust red, bruise purple and black palette, still watercolor on paper. No text.

---

## 3. Персонажи — спрайты (приоритет №2)

### Общие требования
- **Полный рост, профиль, лицом вправо.** Влево игра отражает спрайт сама.
- Стиль, пропорции и толщина линий — как у референса Миры. Прикладывайте `CH01_mira_ref.png`.
- Прозрачный фон, без тени на полу.
- **Сначала референс-лист** (4 вида: анфас, ¾, профиль вправо, спина), как у Миры. Отдельный `idle` получится, если потом попросить *«only the right-facing profile view, full body, transparent background»*.

### 3.1 Тётя Лена — `Files/persons/CH02_aunt_ref.png` + `aunt_idle.png`
- **Роль:** за ужином громко прихлёбывает чай — триггер. Говорит заботливо, но давит.
- **В игре** сидит на табурете у стола. Ноги игра скрывает сама: обрезает спрайт по бёдрам, их закрывает стол. Поэтому нужна обычная стоящая поза.

> **Prompt:** Character reference sheet, 4 views (front, three-quarter, right-facing profile, back), full body, same proportions and art style as the attached girl's reference. Aunt Lena, about 45, tired caring but overbearing woman: plump, short permed reddish-brown hair, a faded floral house robe over a turtleneck, slippers, holding a big enamel mug of tea with a red flower pattern. Weary kind face with a tight polite smile. Transparent background. + STYLE

### 3.2 Дядя Гена — `Files/persons/CH03_uncle_ref.png` + `uncle_idle.png`
- **Роль:** чавкает за ужином — главный триггер кухни. Шутит громко, не замечает Миру.
- **В игре** сидит, как тётя.

> **Prompt:** Character reference sheet, 4 views (front, three-quarter, right-facing profile, back), full body, same proportions and art style as the attached girl's reference. Uncle Gena, about 50, heavy-set, balding with a thick moustache, stretched vest top under an open checked flannel shirt, track pants, holding a fork. Loud, jovial, oblivious expression, cheeks slightly full as if chewing. Transparent background. + STYLE

### 3.3 Даня — `Files/persons/CH04_danya_ref.png` + `danya_idle.png`
- **Роль:** одноклассник Алисы, 14–15 лет. Нервно щёлкает ручкой (звуковой триггер) и крутит на пальце брелок (мизокинезия).
- **В игре** стоит на месте, ходьба не нужна.
- **Брелок** игра сейчас рисует сама. Если на спрайте брелок висит у правой руки — это хорошо, но тогда он будет «статичным».

> **Prompt:** Character reference sheet, 4 views (front, three-quarter, right-facing profile, back), full body, same proportions and art style as the attached girl's reference. Danya, a lanky 15-year-old boy: messy dark hair falling over the eyes, oversized dark-blue school windbreaker over a grey hoodie, worn jeans, beat-up sneakers. A ballpoint pen in his left hand, his right index finger raised with a small keychain ring on it. Fidgety, guarded, sad expression. Transparent background. + STYLE

### 3.4 По желанию — кадры анимации (можно позже)

| Файл | Что | Зачем |
|---|---|---|
| `danya_twirl.png` | 4–6 кадров: брелок крутится на пальце, вид в профиль | живая мизокинезия вместо брелка, нарисованного кодом |
| `uncle_chew.png` | 3–4 кадра: жуёт с открытым ртом, профиль, по пояс | анимация триггера |
| `aunt_sip.png` | 3–4 кадра: подносит кружку ко рту, профиль, по пояс | анимация триггера |

Промпт для листа кадров:

> Sprite sheet, N frames in one horizontal row, evenly spaced, identical character, scale and position in every frame, right-facing profile: [описание действия]. Transparent background. + STYLE

Под эти анимации нужна небольшая доработка кода — скажите, если делаете.

---

## 4. Портреты для диалогов (приоритет №2)

### Общие требования
- Грудь и голова, лицо ¾ вправо.
- Квадрат 512×512 на клетку.
- Лист 3×2: шесть эмоций, по одной на клетку, с одинаковым масштабом и положением головы. Так сделаны листы Миры.
- Ровный светлый бумажный фон или прозрачный.

**Минимум для каждого — `neutral`.** Остальные эмоции я пропишу в сценарии, когда они появятся.

| Персонаж | Лист | Эмоции (слева направо, сверху вниз) |
|---|---|---|
| Тётя Лена | `Files/persons/aunt_emotions.png` | neutral, smile (натянутая), worried, annoyed, disappointed, sipping (с кружкой у губ) |
| Дядя Гена | `Files/persons/uncle_emotions.png` | neutral, laughing, chewing (рот открыт, жуёт), annoyed, angry, smug |
| Даня | `Files/persons/danya_emotions.png` | neutral, nervous (щёлкает ручкой), surprised, smirk, sad, warm (смущённая полуулыбка) |

> **Prompt (пример для Дани):** Character expression sheet: 3 columns × 2 rows grid of equal square cells, the same boy in every cell, head and shoulders, three-quarter view facing right, identical scale and head position. Expressions in order: neutral, nervous (clicking a pen near his face), surprised, smirk, sad, warm shy half-smile. Same character as the attached reference sheet. Plain light paper background, no grid lines, no text. + STYLE

---

## 5. Мелкие предметы (по желанию)

Сейчас игра рисует их цветными фигурами. Подключение арта вместо фигур — небольшая доработка кода.

| Файл | Что |
|---|---|
| `Files/items/umbrella_closed.png` | жёлтый зонт-трость, сложенный, висит на крючке (вертикально) |
| `Files/items/umbrella_open.png` | тот же зонт раскрытый, вид сбоку — ширма во дворе |
| `Files/items/lighter.png` | зажигалка (улика), маленькая, потёртая |
| `Files/items/icon_umbrella.png`, `icon_lighter.png` | иконки для инвентаря, 128×128 |
| `Files/items/cassette_player.png` | кассетный плеер Миры — для HUD |

> **Prompt:** Single game item on a transparent background, centered, no shadow: [предмет]. + STYLE

---

## 6. Порядок работы

1. **Фоны:** `BG03_room` → `BG03_room_underside` → `BG04_yard` → `BG04_yard_underside`.
2. **Референс-листы:** тётя, дядя, Даня, затем их `idle`.
3. **Портреты:** сначала хотя бы `neutral` для всех троих, потом полные листы.
4. Анимации и предметы — по желанию.

После каждой партии скажите мне, что положили в `Files/`. Я добавлю файлы в манифест, нарежу их и переставлю кликабельные зоны под новый фон.
