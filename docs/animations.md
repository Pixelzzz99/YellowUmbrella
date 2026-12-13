# Анимации персонажей — пошаговая инструкция

Здесь описано, какие анимации нужны, как сделать каждый кадр в ChatGPT, как проверить результат и куда положить файлы.

---

## 0. Что нужно и зачем

Анимации привязаны к **звуковым триггерам**: игрок должен *видеть* звук, который его раздражает. Кадры проигрываются ровно в момент звука: дядя жуёт, когда слышно чавканье, тётя пьёт, когда слышно прихлёбывание.

| # | Анимация | Кадров | Основа | Приоритет |
|---|---|---|---|---|
| A | Дядя жуёт | 4 | `uncle_sit.png` | 🔴 главный триггер кухни |
| B | Тётя прихлёбывает чай | 4 | `aunt_sit.png` | 🔴 второй триггер кухни |
| C | Даня щёлкает ручкой | 2 | `danya_idle.png` (новый, без брелка) | 🟡 |
| D | Мира вздрагивает за столом | 2 | `mira_sit.png` | ⚪ по желанию |

**Брелок Дани кадрами не делаем.** Его крутит сама игра, нужна только картинка `keychain.png` (см. `docs/art-prompts-2.md`, пункт 2).

> **Сначала нужны сидячие спрайты.** Анимации A, B и D делаются из `aunt_sit.png`, `uncle_sit.png` и `mira_sit.png` (`docs/art-prompts-2.md`, пункт 1). Без них не начинайте: кадры из стоячих спрайтов на кухне не пригодятся.

---

## 1. Главный принцип: каждый кадр — правка одного исходника

ChatGPT не умеет рисовать лист кадров так, чтобы персонаж стоял на месте: от кадра к кадру сдвигается всё — голова, плечи, размер. В игре это выглядит как дрожание.

Поэтому каждый кадр делается **редактированием одного и того же исходного спрайта**. Меняется только одна деталь: рот, рука или кружка.

```
            ┌──────────► кадр 0
исходник ───┼──────────► кадр 1
(uncle_sit) ├──────────► кадр 2
            └──────────► кадр 3
```

❌ Неправильно: исходник → кадр 0 → кадр 1 → кадр 2. Ошибки накапливаются, и к третьему кадру персонаж «уплывает».

---

## 2. Порядок работы в ChatGPT

**Шаг 1. Новый чат на каждую анимацию.** Не смешивайте дядю и тётю в одном чате.

**Шаг 2. Первое сообщение — правила для всего чата.** Приложите исходник и отправьте:

```
I will ask you to make several animation frames of this character. Rules for EVERY frame:
- always edit THIS original image, never a previous result;
- keep the canvas size, the character's size, position, silhouette, pose, clothes, colors and art style absolutely identical;
- change ONLY the detail I describe;
- transparent background, no glow, no shadow, no ground, no stool or furniture.
Reply "ok" and wait for my first frame.
```

**Шаг 3. Кадры по одному.** Каждый промпт из раздела 4 — отдельным сообщением. **Каждый раз прикладывайте исходник заново**, даже если он уже есть в чате: так ChatGPT точно возьмёт его, а не предыдущий кадр.

**Шаг 4. Скачайте кадр и сразу проверьте** (раздел 3). Не подошёл — перегенерируйте этот же кадр тем же промптом. Предыдущий кадр не правьте.

**Шаг 5. Переименуйте файлы точно как в таблицах** и положите их в `Files/persons/anim/`.

---

## 3. Как проверить кадр

Откройте исходник и новый кадр в просмотрщике и быстро переключайтесь между ними (на Mac — Просмотр, стрелки ← →). Так видно любое смещение.

| Проверка | Как должно быть |
|---|---|
| Размер картинки | Ровно как у исходника. Например, 1024×1536 → 1024×1536 |
| Голова и плечи | Не сдвинулись, не выросли и не уменьшились |
| Контур тела, ноги | Совпадают пиксель в пиксель, кроме меняющейся детали |
| Лицо | Тот же человек: нос, усы, причёска, родинки |
| Цвета | Не стали ярче, темнее или «теплее» |
| Фон | Прозрачный. Нет тёмного фона и свечения вокруг фигуры |
| Лишнее | Нет табурета, стола, тени, текста |

**Типичные проблемы:**

| Проблема | Что дописать в промпт |
|---|---|
| Персонаж уменьшился или сдвинулся | `The character must overlap the original exactly — same scale, same position.` |
| Изменилось лицо | `Do not redraw the face, change only the mouth.` |
| Появился фон или свечение | `Remove the background and the glow completely, keep only the character.` |
| Дорисовал табурет | `Remove the stool, keep the character exactly as is.` |
| Изменение слишком слабое | `Make the change clearly visible — exaggerate it slightly, this is a cartoon animation frame.` |

Небольшие сдвиги на 2–5 пикселей не страшны: при подготовке я выровняю кадры по ногам. Перегенерировать стоит, если «поехала» вся фигура.

---

## 4. Промпты по кадрам

Перед каждым промптом приложите исходник.

### A. Дядя жуёт
Исходник: `uncle_sit.png`. Файлы: `uncle_chew_0.png … uncle_chew_3.png`.

**Как проигрывается:** 0 → 1 → 2 → 3 → 1 → 2 → 0, примерно 8 кадров в секунду. Это один «заход» чавканья под звук `chew`.

| Кадр | Что на нём |
|---|---|
| 0 | вилка с котлетой у самого рта, рот закрыт — «замах» |
| 1 | рот широко открыт, котлета откушена, видна еда |
| 2 | рот полуоткрыт, щёки надуты, крошки на усах |
| 3 | рот закрыт, щёки надуты, челюсть сдвинута вбок |

**uncle_chew_0**
```
Edit this original image. Change ONLY his mouth and fork: the fork with a piece of cutlet is right at his closed lips, about to bite. Everything else identical — canvas, size, position, body, face, clothes. Transparent background.
```

**uncle_chew_1**
```
Edit this original image. Change ONLY his mouth and fork: mouth wide open mid-bite, chewed food visible inside, the fork pulled slightly away from his mouth with a bitten piece of cutlet. Everything else identical — canvas, size, position, body, face, clothes. Transparent background.
```

**uncle_chew_2**
```
Edit this original image. Change ONLY his mouth and cheeks: mouth half-open and chewing loudly, cheeks puffed out, a few crumbs stuck in his moustache. The fork stays lowered near his chin. Everything else identical — canvas, size, position, body, face, clothes. Transparent background.
```

**uncle_chew_3**
```
Edit this original image. Change ONLY his mouth and jaw: mouth closed, cheeks puffed, the lower jaw shifted to one side mid-chew, lips smacking. The fork stays lowered near his chin. Everything else identical — canvas, size, position, body, face, clothes. Transparent background.
```

---

### B. Тётя прихлёбывает чай
Исходник: `aunt_sit.png`. Файлы: `aunt_sip_0.png … aunt_sip_3.png`.

**Как проигрывается:** 0 → 1 → 2 → 3 → 3 → 2 → 1 → 0, примерно 6 кадров в секунду. Кадр 3 держится дольше — это момент громкого «хлюп» под звук `slurp`.

| Кадр | Что на нём |
|---|---|
| 0 | кружка на уровне груди (как в исходнике) |
| 1 | кружка поднята к подбородку |
| 2 | кружка у губ, губы трубочкой, глаза прикрыты |
| 3 | кружка у губ, голова чуть запрокинута, щёки втянуты |

**aunt_sip_0**
```
Edit this original image. Keep it exactly as it is — mug held in both hands at chest height, lips closed. Only clean up the edges, transparent background. Canvas, size, position identical.
```

**aunt_sip_1**
```
Edit this original image. Change ONLY her arms, hands and the mug: both hands raise the enamel mug up to her chin, steam rising from it. Head, face, body and legs identical — canvas, size, position, clothes. Transparent background.
```

**aunt_sip_2**
```
Edit this original image. Change ONLY her arms, hands, the mug and her mouth: the mug is pressed to her lips, lips pursed forward into a funnel, eyes half-closed. Body and legs identical — canvas, size, position, clothes. Transparent background.
```

**aunt_sip_3**
```
Edit this original image. Change ONLY her arms, hands, the mug, mouth and a slight head tilt: the mug is pressed to her lips and tilted up, her head tipped back slightly, cheeks sucked in during a loud slurp, eyes closed. Body and legs identical — canvas, size, position, clothes. Transparent background.
```

---

### C. Даня щёлкает ручкой
Исходник: **новый** `danya_idle.png`, без брелка. Файлы: `danya_click_0.png`, `danya_click_1.png`.

**Как проигрывается:** 0 → 1 → 0 на каждый щелчок `pen_click`, кадр 1 показывается около 0,1 с.

| Кадр | Что на нём |
|---|---|
| 0 | большой палец лежит над кнопкой ручки |
| 1 | кнопка вдавлена, палец прижат |

**danya_click_0**
```
Edit this original image. Change ONLY his left hand holding the pen: his thumb rests on the top button of the ballpoint pen, ready to press. Everything else identical — canvas, size, position, body, raised right hand, face, clothes. Transparent background.
```

**danya_click_1**
```
Edit this original image. Change ONLY his left hand holding the pen: his thumb presses the top button of the ballpoint pen all the way down, knuckle tense. Everything else identical — canvas, size, position, body, raised right hand, face, clothes. Transparent background.
```

Штрихи-«щелчки» на кадрах не рисуйте. Звуковые кольца уже рисует игра.

---

### D. Мира вздрагивает за столом (по желанию)
Исходник: `mira_sit.png` (вид со спины). Файлы: `mira_sit_flinch_0.png`, `mira_sit_flinch_1.png`.

**Как проигрывается:** при каждом триггере за столом Мира на мгновение вжимает голову в плечи: 0 → 1 → 0.

| Кадр | Что на нём |
|---|---|
| 0 | как исходник |
| 1 | плечи подняты к ушам, голова втянута, спина сжата |

**mira_sit_flinch_0**
```
Edit this original image. Keep it exactly as it is, only clean up the edges. Transparent background. Canvas, size, position identical.
```

**mira_sit_flinch_1**
```
Edit this original image. Change ONLY her shoulders, neck and head: she flinches — shoulders pulled up to her ears, head pulled down between them, back tensed and slightly curled. Legs, feet, hair, clothes and position identical — same canvas and size. Transparent background.
```

---

## 5. Куда положить и как назвать

```
Files/persons/anim/
├── uncle_chew_0.png
├── uncle_chew_1.png
├── uncle_chew_2.png
├── uncle_chew_3.png
├── aunt_sip_0.png
├── aunt_sip_1.png
├── aunt_sip_2.png
├── aunt_sip_3.png
├── danya_click_0.png
├── danya_click_1.png
├── mira_sit_flinch_0.png      (по желанию)
└── mira_sit_flinch_1.png      (по желанию)
```

**Правила:**
- Имена — строчными латинскими буквами, нумерация с нуля.
- Размер картинки не меняйте и не обрезайте. Подготовка кадров — моя часть.
- Все кадры одной анимации должны быть одного размера, того же, что у исходника.
- Можно присылать частями: например, сначала только дядю.

---

## 6. Что сделаю я, когда кадры придут

1. **Подготовка:** уберу свечение, выровняю кадры по ногам, приведу к размеру игровых спрайтов.
2. **Синхронизация со звуком:** кадры запускаются в момент звука триггера.
   - Дядя жуёт под `chew`, тётя пьёт под `slurp`, Даня щёлкает под `pen_click`.
   - В Бережном режиме вместо звука идёт мягкий импульс, и анимация играет под него — визуальный сигнал остаётся.
3. **Реакция Миры:** если будет анимация D, Мира вздрагивает на каждый слышимый триггер. С Кассетой и в Бережном режиме — слабее.
4. **Изнанка:** с ростом Шкалы Срыва анимации ускоряются и становятся резче. Если будут спрайты Изнанки персонажей, кадры перетекут в них.
5. **Проверка:** прогоню тесты и сниму скриншоты сцены ужина, чтобы вы увидели результат.

---

## 7. Короткий чек-лист

- [ ] Готовы сидячие спрайты `aunt_sit`, `uncle_sit` (и `mira_sit` для D)
- [ ] Готов новый `danya_idle` без брелка (для C)
- [ ] Новый чат на каждую анимацию, первым сообщением — правила
- [ ] Каждый кадр — из исходника, исходник прикладывается каждый раз
- [ ] Каждый кадр проверен переключением с исходником
- [ ] Имена файлов как в разделе 5, папка `Files/persons/anim/`
- [ ] Написать мне, что кадры готовы
