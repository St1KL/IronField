# Project Ironfield — Godot 4 Starter

## Быстрый старт

### 1. Установка
- Скачай Godot 4.2+ с godotengine.org
- Открой папку проекта через "Import"

### 2. Autoload — ОБЯЗАТЕЛЬНО
Project → Project Settings → Autoload, добавь:

| Название          | Путь                                    |
|-------------------|-----------------------------------------|
| GameManager       | res://scripts/systems/GameManager.gd    |
| MemorialManager   | res://scripts/systems/MemorialManager.gd|
| SquadManager      | res://scripts/systems/SquadManager.gd   |
| MissionManager    | res://scripts/systems/MissionManager.gd |
| PostProcessManager| res://scripts/systems/PostProcessManager.gd |
| DialogueSystem    | res://scripts/systems/DialogueSystem.gd |

### 3. Создать главную сцену
Создай scenes/main.tscn:
```
Node3D (main.gd)
├── Camera3D (IronfieldCamera.gd)
├── WorldEnvironment
├── SquadSpawnPoints
│   ├── Marker3D (позиция 1)
│   ├── Marker3D (позиция 2)
│   └── Marker3D (позиция 3)
├── EnemySpawnPoints
│   ├── Marker3D
│   └── Marker3D
└── NavigationRegion3D (для AI)
```

### 4. Солдат — создать сцену
Создай scenes/components/soldier.tscn:
```
CharacterBody3D (Soldier.gd)
├── CollisionShape3D (CapsuleShape)
├── Mesh (Node3D) ← сюда твой .glb солдат
│   └── AnimationPlayer
├── GunPivot (Node3D)
│   └── Muzzle (Node3D)
└── NavigationAgent3D
```

### 5. Враг — создать сцену
Создай scenes/components/enemy.tscn:
```
CharacterBody3D (Enemy.gd)
├── CollisionShape3D
├── Mesh (Node3D)
│   └── AnimationPlayer
├── GunPivot/Muzzle
├── NavigationAgent3D
└── DetectionArea (Area3D) — сфера радиус 15
```

### 6. Пуля — создать сцену
Создай scenes/components/bullet.tscn:
```
Node3D (Bullet.gd)
└── MeshInstance3D (маленькая сфера)
```

### 7. Назначить в Main
В main.tscn выдели корневой узел, в инспекторе:
- soldier_scene → scenes/components/soldier.tscn
- enemy_scene → scenes/components/enemy.tscn
- bullet_scene → scenes/components/bullet.tscn

### 8. Добавить анимации
После Mixamo закинь FBX в:
assets/characters/soviet_soldier/

Анимации в AnimationPlayer солдата:
- rifle_idle
- rifle_walk
- run
- death
- hit_reaction
- reload
- prone_idle
- crawl

---

## Структура папок

```
ironfield/
├── assets/
│   ├── characters/
│   │   └── soviet_soldier/
│   │       └── textures/
│   ├── weapons/
│   ├── buildings/
│   ├── environment/
│   ├── sounds/
│   │   ├── sfx/
│   │   └── music/
│   └── ui/
├── scenes/
│   ├── missions/       ← сцены миссий
│   ├── ui/             ← UI сцены
│   └── components/     ← soldier.tscn, enemy.tscn, bullet.tscn
├── scripts/
│   ├── player/         ← Soldier.gd, IronfieldCamera.gd, Bullet.gd
│   ├── enemies/        ← Enemy.gd
│   ├── systems/        ← все менеджеры
│   └── ui/             ← HUD.gd, MemorialScreen.gd
└── resources/
    ├── veteran_names.json
    └── dialogues/      ← JSON файлы диалогов
```

---

## Настройки освещения (Foxhole + CoD2 стиль)

WorldEnvironment → Environment:
- SSAO: включён, radius 0.8, intensity 1.5
- Fog: включён, density 0.002
- Adjustment: brightness 1.1, contrast 1.05, saturation 0.9
- Glow: включён, threshold 0.9, intensity 0.3

DirectionalLight3D (солнце):
- Color: #FFE8B0
- Energy: 2.2
- Rotation: -55°X, 35°Y
- Shadows: включены

DirectionalLight3D (заполняющий):
- Color: #7090B0
- Energy: 0.6
- Rotation: -30°X, -145°Y

---

## Камера

Camera3D параметры:
- FOV: 45°
- Position: (0, 18, 12)
- Rotation X: -56°
- Скрипт: IronfieldCamera.gd
