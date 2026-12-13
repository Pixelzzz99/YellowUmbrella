# Партия 2: что переделать и что догенерировать

Документ составлен по скриншотам игры с уже подключённым артом.
Задачи идут по приоритету: сверху то, что сильнее всего бросается в глаза.

## Статус

| | Что | Файлы |
|---|---|---|
| ✅ | Фоны комнаты и двора + Изнанка | `BG03_room*`, `BG04_yard*` |
| ✅ | Тётя, дядя, Даня — стоя | `*_idle.png`, `CH0*_ref.png` |
| ✅ | Портреты тёти и дяди | `aunt_emotions.png`, `uncle_emotions.png` |
| ✅ | Зонт сложенный и раскрытый | `umbrella_closed.png`, `umbrella_open.png` |
| ✅ 1 | **Сидячие позы на кухне** — Мира, тётя, дядя | `mira_sit`, `aunt_sit`, `uncle_sit` |
| ✅ 2 | **Даня без брелка + отдельный брелок** | `danya_idle` (заново), `keychain` |
| ✅ 2б | **Раскрытый зонт-ширма заново** (раздел в конце) | `umbrella_open` |
| ✅ 3 | Портреты Миры и Дани в стиле взрослых | 4 листа эмоций |
| ✅ 4 | Предметы: зажигалка, иконки, плеер | `lighter`, `icon_*`, `cassette_player` |
| ⚪ 5 | Анимации → `docs/animations.md` | `uncle_chew_*`, `aunt_sip_*`, `danya_click_*` |
| ⚪ 6 | Изнанка персонажей | `*_sit_underside` |

🔴 — заметный дефект, 🟡 — заметно улучшит, ⚪ — по желанию.

---

## Как генерировать

### Правила
1. **Прикладывайте референсы в каждый чат.** У каждой задачи указано, какие картинки нужны.
2. **Где написано «Edit this image» — редактируйте готовую картинку**, а не генерируйте заново. Так сохраняются лицо, одежда и пропорции.
3. **Фон — прозрачный.** Если не выходит — один ровный светло-серый тон, без градиента, виньетки и свечения вокруг фигуры.
4. **Каждый новый вариант делайте из исходника**, а не из предыдущего результата: иначе ошибки накапливаются.
5. Положите результат в указанную папку с указанным именем и напишите мне. Нарежу и подключу сам.

### Блок стиля (STYLE)
Добавляйте в конец каждого промпта:

```
STYLE: hand-painted watercolor and ink illustration on textured paper, muted desaturated palette, visible paper grain, soft uneven ink outlines, melancholic mood, post-Soviet 1990s atmosphere, same art style, line weight, level of detail and proportions as the attached reference. Transparent background, no shadow on the ground. No text, no letters, no watermark, no grid lines, no borders.
```

---

## 🔴 1. Сидячие позы на кухне

**Проблема.** Сейчас игра берёт стоячие спрайты и обрезает их по бёдрам. Тётя и дядя выглядят так, будто стоят за табуретами. От Миры за столом остаётся «торс» над скатертью, висящий в воздухе.

**Как исправить.** Нужны отдельные спрайты сидя.

**Требования ко всем трём:**
- Фигура целиком, от макушки до ступней. Ступни видны.
- Сидит на невидимом табурете высотой до колена. **Табурет не рисовать:** он уже есть на фоне кухни. Если ChatGPT всё равно его нарисует, попросите: *«Remove the stool, keep the character exactly as is»*.
- Руки на уровне стола: примерно на высоте груди сидящего.
- Масштаб и стиль такие же, как у `*_idle.png`.

### 1.1 Тётя сидя → `Files/persons/aunt_sit.png`
Приложите: `aunt_idle.png`.

```
Edit this image. Same woman, same clothes, same face, same art style and scale — but now she is SITTING in right-facing side profile on an invisible low stool (do NOT draw the stool): knees bent at 90°, feet in plaid slippers flat on the floor, back slightly hunched. She holds the white enamel mug with a red flower in both hands at chest height, as if resting her forearms on a dinner table in front of her. Full body from head to feet. Transparent background.
+ STYLE
```

### 1.2 Дядя сидя → `Files/persons/uncle_sit.png`
Приложите: `uncle_idle.png`.

```
Edit this image. Same man, same clothes, same face, same art style and scale — but now he is SITTING in right-facing side profile on an invisible low stool (do NOT draw the stool): heavy, legs apart, knees bent, feet in sandals flat on the floor, belly resting on his thighs, leaning forward toward a dinner table in front of him. Right hand raises a fork with a piece of cutlet to his open, chewing mouth; left forearm rests at table height. Full body from head to feet. Transparent background.
+ STYLE
```

В игре дядя смотрит влево, к столу. Спрайт всё равно рисуйте **лицом вправо**: отразит игра.

### 1.3 Мира сидя → `Files/persons/mira_sit.png`
Приложите: `CH01_mira_ref.png`.

Табурет Миры стоит **перед столом**, ближе к зрителю. Поэтому лучше всего она смотрится **со спины, вполоборота**: сидит, сжавшись, спиной к нам, лицом к столу и родственникам. Это ещё и работает на одиночество героини.

```
The same girl as in the attached character reference (same hair, mustard hoodie, grey jeans, sneakers, headphones around her neck, backpack removed). She is SITTING on an invisible low stool (do NOT draw the stool), seen from behind in a three-quarter back view, facing away from the viewer toward a dinner table. Shoulders raised and tense, head slightly lowered, hands pressed between her knees, feet on tiptoe under the stool. Full body from head to feet, same scale and art style as the reference. Transparent background.
+ STYLE
```

**Что сделаю я:**
- научу игру показывать сидячий спрайт без обрезки;
- посажу персонажей точно на табуреты фона.

---

## 🔴 2. Даня: убрать брелок со спрайта

**Проблема.** На `danya_idle.png` нарисован бежевый брелок, а поверх игра крутит свой жёлтый кружок. Получается два брелка, и выглядит это как ошибка.

**Как исправить.** Даня держит поднятый палец с пустым кольцом. Брелок — отдельная картинка, игра будет крутить её вокруг пальца. Это проще и надёжнее, чем 6 кадров анимации.

### 2.1 Даня без брелка → `Files/persons/danya_idle.png` (заменить)
Приложите: текущий `danya_idle.png`.

```
Edit this image. Keep the boy, his pose, clothes, backpack, pen, size and position absolutely identical. Change ONLY his raised right hand: remove the keychain completely — the index finger is still raised, with just a thin empty metal key ring around it. Transparent background.
+ STYLE
```

### 2.2 Брелок → `Files/items/keychain.png`
Приложите: текущий `danya_idle.png` (как образец брелка).

```
Single small game item, centered, transparent background, no shadow: the keychain from the attached image — a small metal split ring at the very TOP CENTER of the image, with two old worn keys and a small scuffed beige plastic charm hanging straight down from it. Simple, readable at small size.
+ STYLE
```

Кольцо обязательно **вверху по центру**: вокруг этой точки игра будет вращать брелок.

**Что сделаю я:** заменю жёлтый кружок нарисованным брелком. Он будет крутиться на пальце со смазанным следом.

---

## 🟡 3. Портреты Миры и Дани в одном стиле со взрослыми

**Проблема.** Тётя и дядя нарисованы как книжная иллюстрация: фактура кожи, морщины, детальные волосы. Мира и Даня — ближе к аниме: большие глаза, гладкие лица. В одном диалоговом окне это заметно.

**Как исправить.** Перерисовать портреты подростков, взяв портрет тёти как образец стиля.

**Что приложить в каждый чат — две картинки:**
1. `aunt_emotions.png` — **образец стиля**;
2. референс персонажа: `CH01_mira_ref.png` или `CH04_danya_ref.png`.

**Как устроен лист:** сетка 3×2 из квадратных клеток, в каждой грудь и голова, лицо ¾ вправо. Голова одного размера и на одном месте во всех клетках.

Старые файлы перед заменой сохраните куда-нибудь на всякий случай.

### Начало промпта — одинаковое для всех листов

```
Character expression sheet: a 3 columns × 2 rows grid of equal square cells, the same character in every cell, head and shoulders, three-quarter view facing right, identical scale and head position in every cell.
Match the rendering of IMAGE 1 exactly (style reference): painterly storybook realism, textured skin with freckles and dark circles, detailed individual strands of hair, the same line work and watercolor texture. Do NOT use an anime style: normal-sized eyes, natural proportions. The character's identity and clothes come from IMAGE 2 (character reference). Keep the character looking their real age — a teenager.
```

### 3.1 Мира, лист 1 → `Files/persons/Mira_emotions.png` (заменить)

```
[начало промпта]
Mira, 14-year-old girl: messy shoulder-length brown bob, tired grey eyes with dark circles, freckles, oversized worn mustard-yellow hoodie with frayed edges, big vintage headphones around her neck.
Expressions in reading order:
1) neutral — tired, withdrawn, guarded;
2) angry — frowning, jaw clenched;
3) disgust — nose wrinkled, upper lip curled, pulling her head away;
4) panic — eyes wide, both hands pressed over her ears;
5) soft smile — small shy smile, eyes softer;
6) exhausted — eyelids heavy, shoulders slumped, empty look.
+ STYLE
```

### 3.2 Мира, лист 2 → `Files/persons/mira_emotions_2.png` (заменить)

```
[начало промпта]
Mira — same description as above.
Expressions in reading order:
1) smile — a real open smile, rare and warm;
2) rage — screaming, face flushed, eyes squeezed, tendons on the neck;
3) sulky — pouting, looking away;
4) sad — eyes wet, looking down;
5) crying — tears running down her cheeks, trembling mouth;
6) numb — blank empty stare, no expression at all.
+ STYLE
```

### 3.3 Мира, крупные планы → `Files/persons/emotions.png` (заменить)
Это **2 клетки в ряд**. Используются на стартовом экране и в финале.

```
Two equal square cells side by side, the same girl (Mira, description as above), same style reference rules.
1) panic close-up — extreme close-up of her face, eyes wide open with tiny pupils, hands pressed hard against her ears, hair messy;
2) relief — eyes closed, headphones ON her ears, exhaling, a faint calm smile.
+ STYLE
```

### 3.4 Даня → `Files/persons/danya_emotions.png` (заменить)

```
[начало промпта]
Danya, lanky 15-year-old boy: messy curly dark-brown hair falling over his eyes, freckles, dark circles, grey hoodie under a navy windbreaker with a light chevron stripe, a backpack strap on his shoulder.
Expressions in reading order:
1) neutral — guarded, tired;
2) nervous — clicking a ballpoint pen near his face, a drop of sweat;
3) surprised — eyes wide, mouth slightly open;
4) smirk — lopsided half-smile, eyes narrowed;
5) sad — looking down, eyebrows raised;
6) warm — shy embarrassed half-smile, slight blush.
+ STYLE
```

---

## 🟡 4. Мелкие предметы

Каждый предмет — отдельная картинка: по центру, без тени, на прозрачном фоне. Размер не важен — уменьшу сам.

### 4.1 Зажигалка → `Files/items/lighter.png`
Улика у жёлтого гаража. Сейчас там только мерцающий блик.

```
Single small game item, centered, transparent background, no shadow: a cheap worn plastic lighter, translucent dark red, scratched, a letter-like scratch and a tiny yellow umbrella sticker on its side, a glint of light on its metal top, lying on its side.
+ STYLE
```

### 4.2 Иконки инвентаря → `Files/items/icon_umbrella.png`, `Files/items/icon_lighter.png`
Сейчас в инвентаре цветные квадраты.

```
Inventory icon for a 2D adventure game, square, centered, transparent background, no shadow, simple bold readable silhouette: [a closed yellow umbrella, placed diagonally] / [a worn dark red plastic lighter].
+ STYLE
```

### 4.3 Кассетный плеер → `Files/items/cassette_player.png`
Для индикатора Кассеты в правом верхнем углу.

```
Single game item, centered, transparent background, no shadow: an old beige portable cassette player, front view, a cassette visible behind a small window, worn buttons, a tangled headphone cable plugged in.
+ STYLE
```

---

## ⚪ 5. Анимации

Вынесены в отдельный файл с пошаговой инструкцией: **`docs/animations.md`**.

---

## ⚪ 6. Изнанка персонажей (по желанию)

Сейчас на Изнанке становится кошмарным только фон, а тётя и дядя остаются почти обычными — их лишь искажает эффект экрана. Если у них будет своя версия для Изнанки, ужин станет по-настоящему страшным.

Делайте **из сидячих спрайтов**, поза и контур не должны меняться:

### 6.1 Дядя → `Files/persons/uncle_sit_underside.png`

```
Edit this image. Keep the pose, silhouette, size and position identical. Turn him into a nightmare version: his chewing mouth stretched unnaturally wide across half of his face, too many wet teeth, food falling out, skin greyish, eyes sunk into dark holes. Dark rust red and bruise purple palette, still watercolor on paper. Transparent background.
+ STYLE
```

### 6.2 Тётя → `Files/persons/aunt_sit_underside.png`

```
Edit this image. Keep the pose, silhouette, size and position identical. Turn her into a nightmare version: her lips elongated into a long trembling funnel sucking from the mug, the tea is black and steaming like smoke, eyes rolled back and blank, curls turned into tangled wires. Dark rust red and bruise purple palette, still watercolor on paper. Transparent background.
+ STYLE
```

**Что сделаю я:** при росте Шкалы Срыва персонаж будет плавно перетекать в свою Изнанку, так же как фон.

---

## Чего не трогаем

Хорошо смотрятся — менять не нужно:
- все фоны и их Изнанка;
- Мира стоя и при ходьбе;
- тётя, дядя и Даня стоя (кроме брелка у Дани);
- портреты тёти и дяди;
- сложенный зонт в комнате.

---

## 🔴 Раскрытый зонт-ширма → `Files/items/umbrella_open.png` (заменить)

**Проблема текущего зонта:**
- нарисован сбоку и по диагонали, ручкой вниз-вправо — в воздухе он выглядит как упавший предмет, а не как ширма;
- вокруг него тёплое свечение;
- по цвету и пятнам он не совпадает со сложенным зонтом из комнаты.

**Каким должен быть.** Зонт **спереди, куполом к зрителю, как круглый щит**: сразу читается «закрываю обзор». Ручка торчит строго вниз из-под купола по центру. Это тот же зонт, что висит в комнате.

Приложите: `Files/items/umbrella_closed.png` — чтобы ткань, пятна и ручка совпали.

```
The same umbrella as in the attached image (same faded mustard-yellow fabric, same rust-red stains, same metal tip caps, same curved reddish-brown wooden handle), now fully OPEN and seen from the FRONT: the outer side of the dome faces the viewer like a round shield, tilted very slightly toward the viewer, perfectly symmetrical left to right. 8 panels with visible seams, the scalloped edge with small metal tips, slightly dented and worn. The straight shaft and the curved wooden handle stick straight DOWN out of the bottom center below the canopy. The canopy fills about 85% of the image width, the handle reaches the bottom edge. Wide composition, about 4:3.
Isolated object on a fully transparent background: no glow, no halo, no backlight, no light rays, no shadow, no ground.
STYLE: hand-painted watercolor and ink illustration on textured paper, muted desaturated palette, visible paper grain, soft uneven ink outlines, same art style and line weight as the attached reference. No text, no letters, no watermark, no borders.
```

**Если ChatGPT всё равно делает тёмный фон со свечением,** допишите: *«Remove the dark background and the glow completely, keep only the umbrella»*.

**Что сделаю я:**
- центр купола встанет ровно на брелок;
- зонт появится с коротким «раскрытием» и будет слегка покачиваться, чтобы не выглядел наклейкой.
