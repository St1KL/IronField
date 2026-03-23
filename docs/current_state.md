# Project Ironfield — Текущее состояние

_Обновлено: Март 2026_

---

## ✅ СДЕЛАНО

### Документация
- [x] GDD v0.3 (полный, 13 разделов) — `docs/gdd.md`
- [x] master_context.md — архитектура и решения
- [x] current_state.md — этот файл

### Godot проект — код
- [x] `GameManager.gd` — центральный менеджер состояния (Autoload)
- [x] `MemorialManager.gd` — Книга Памяти, имена ветеранов (Autoload)
- [x] `SquadManager.gd` — управление отрядом, переключение солдат (Autoload)
- [x] `MissionManager.gd` — задачи, прогресс миссии (Autoload)
- [x] `PostProcessManager.gd` — динамическое настроение сцены (Autoload)
- [x] `DialogueSystem.gd` — система диалогов, очередь (Autoload)
- [x] `DialogueTrigger.gd` — зона-триггер для диалогов
- [x] `Soldier.gd` — игровой персонаж, движение, стрельба, здоровье
- [x] `IronfieldCamera.gd` — камера 56°, следование, перелёт
- [x] `Bullet.gd` — пуля с raycast и вспышкой
- [x] `Enemy.gd` — AI (патруль → тревога → бой → отступление)
- [x] `HUD.gd` — интерфейс (здоровье, патроны, имя солдата)
- [x] `MemorialScreen.gd` — экран памяти после миссии
- [x] `main.gd` — главная сцена, спавн, среда, соединение систем
- [x] `project.godot` — с Autoload прописанным (не нужно вручную)

### 3D ассеты
- [x] Советский солдат — зимняя шинель, 5641 треугольник
- [x] Текстуры — в Substance Painter, Foxhole стиль
- [x] Ретопология через Quad Remesher

### Исправленные ошибки (v0.2 → v0.3)
- [x] `MemorialManager` — ошибка типов `Array[Dictionary]` → `Array`
- [x] `IronfieldCamera` — unused parameter `delta`
- [x] `DialogueSystem` — unused variable `data`
- [x] `GameManager` — убраны неиспользуемые signals
- [x] Удалены дубликаты: `soldier.gd`, `squad_manager.gd`, `game_manager.gd`
- [x] `project.godot` — Autoload прописан автоматически

---

## 🔄 В ПРОЦЕССЕ

- [ ] Mixamo — скачаны анимации, ещё не импортированы в Godot
- [ ] Сцены `.tscn` не созданы (только скрипты)

---

## ⏳ СЛЕДУЮЩИЕ ШАГИ (по порядку)

### Шаг 1 — Создать базовые сцены в Godot
```
scenes/components/soldier.tscn   — персонаж игрока
scenes/components/enemy.tscn     — враг
scenes/components/bullet.tscn    — пуля
scenes/main.tscn                 — тестовая сцена
```

### Шаг 2 — Импортировать солдата
```
1. Закинуть FBX из Mixamo в assets/characters/soviet_soldier/
2. Импортировать как Scene (With Skin — основной файл)
3. Остальные анимации — как Animation Library
4. Назначить текстуры через StandardMaterial3D
```

### Шаг 3 — Собрать soldier.tscn
```
CharacterBody3D (Soldier.gd)
├── CollisionShape3D (CapsuleShape, h=1.8, r=0.35)
├── Mesh (Node3D) ← импортированный .glb
│   └── AnimationPlayer
├── GunPivot (Node3D, позиция ~правая рука)
│   └── Muzzle (Node3D)
└── NavigationAgent3D
```

### Шаг 4 — Собрать enemy.tscn
```
CharacterBody3D (Enemy.gd)
├── CollisionShape3D
├── Mesh + AnimationPlayer
├── GunPivot/Muzzle
├── NavigationAgent3D
└── DetectionArea (Area3D, CollisionShape сфера r=15)
```

### Шаг 5 — Собрать main.tscn и запустить
```
Node3D (main.gd)
├── Camera3D (IronfieldCamera.gd)
├── WorldEnvironment
├── DirectionalLight3D x2
├── NavigationRegion3D + MeshInstance (земля)
├── SquadSpawnPoints (Node3D с дочерними Marker3D)
└── EnemySpawnPoints (Node3D с дочерними Marker3D)
```

### Шаг 6 — HUD сцена
```
scenes/ui/hud.tscn — CanvasLayer с UI элементами
```

### Шаг 7 — Первый тест
Запустить, проверить движение + стрельба + AI

### Шаг 8 — Настроить анимации
AnimationTree с переходами между состояниями

### Шаг 9 — Первая миссия
Сталинград, переправа — 3 задачи, диалоги, враги

---

## 🐛 ИЗВЕСТНЫЕ ПРОБЛЕМЫ

| Проблема | Статус |
|---|---|
| Анимации не подключены | Ожидает создания сцен |
| HUD не имеет .tscn | Следующий шаг |
| NavigationMesh не настроен | При создании main.tscn |
