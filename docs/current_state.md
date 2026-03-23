# Project Ironfield — Текущее состояние

_Обновлено: Март 2026_

---

## ✅ СДЕЛАНО

### Код (все скрипты рабочие)
- [x] `Soldier.gd` — движение WASD, поворот к мыши, стрельба, здоровье, анимации авто
- [x] `IronfieldCamera.gd` — камера 56° Foxhole стиль, следует за солдатом, телепорт при смене
- [x] `Bullet.gd` — физический raycast, урон, вспышка
- [x] `Enemy.gd` — AI патруль→тревога→бой→отступление, NavigationAgent
- [x] `GameManager.gd` — состояние игры, кампании (Autoload)
- [x] `MemorialManager.gd` — Книга Памяти, имена ветеранов (Autoload)
- [x] `SquadManager.gd` — отряд, переключение солдат (Autoload)
- [x] `MissionManager.gd` — задачи, прогресс (Autoload)
- [x] `PostProcessManager.gd` — динамическое настроение сцены (Autoload)
- [x] `DialogueSystem.gd` — очередь диалогов (Autoload)

### Сцены
- [x] `Soldier.tscn` — куб-плейсхолдер, готов к замене на GLB
- [x] `Enemy.tscn` — куб-плейсхолдер красный
- [x] `bullet.tscn` — маленькая сфера
- [x] `Main.tscn` — тестовая сцена, всё подключено

### 3D Ассеты (ещё не в сцене)
- [x] Советский зимний солдат — GLB с анимациями Mixamo
- [x] Советский летний солдат — GLB
- [x] Немецкие солдаты (3 варианта) — GLB
- [x] Танк Т-26 — GLB с текстурами

---

## 🔄 В ПРОЦЕССЕ

- [ ] Подключить GLB солдатов к Soldier.tscn (заменить куб)
- [ ] Подключить GLB врагов к Enemy.tscn
- [ ] NavigationMesh в Main.tscn (враги пока не двигаются по карте)
- [ ] HUD (здоровье, патроны)

---

## ⏳ СЛЕДУЮЩИЕ ШАГИ

### Шаг 1 — NavigationMesh
```
Main.tscn → добавить NavigationRegion3D
Mesh → земля → NavigationMesh
Bake — враги начнут двигаться
```

### Шаг 2 — Заменить кубы на GLB
```
Soldier.tscn — убрать BoxMesh, добавить GLB солдата
Enemy.tscn   — убрать BoxMesh, добавить GLB немца
```

### Шаг 3 — HUD
```
scenes/ui/hud.tscn — CanvasLayer
  HealthBar, AmmoLabel, SoldierName
```

### Шаг 4 — Первая миссия
```
scenes/missions/stalingrad_01.tscn
  Карта, враги, диалоги, задачи
```

---

## 🐛 ИЗВЕСТНЫЕ ПРОБЛЕМЫ

| Проблема | Статус |
|---|---|
| Враги не двигаются — нет NavigationMesh | Следующий шаг |
| Нет HUD | Следующий шаг |
| Анимации только у советского зимнего | При замене кубов |
