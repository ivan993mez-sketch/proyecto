extends Node

# Pure data catalog separated cleanly from logic and UI.
# Supports Russian (default) and English localization seamlessly.

const ITEMS: Dictionary = {
	# Resources & Materials
	"wood": {"name_ru": "Древесина", "name_en": "Wood", "desc_ru": "Прочное бревно для стройки и огня.", "desc_en": "Sturdy timber for building and fire.", "cat": 0, "stack": 50, "weight": 0.4, "rarity": 0},
	"stick": {"name_ru": "Ветки", "name_en": "Sticks", "desc_ru": "Лёгкие ветки для первых инструментов.", "desc_en": "Light sticks for early tools.", "cat": 0, "stack": 50, "weight": 0.1, "rarity": 0},
	"stone": {"name_ru": "Камень", "name_en": "Stone", "desc_ru": "Крепкий камень для топоров и стен.", "desc_en": "Solid stone for axes and walls.", "cat": 0, "stack": 50, "weight": 0.5, "rarity": 0},
	"fiber": {"name_ru": "Волокно", "name_en": "Fiber", "desc_ru": "Растительные волокна для верёвок и ткани.", "desc_en": "Plant fibers for rope and cloth.", "cat": 0, "stack": 50, "weight": 0.05, "rarity": 0},
	"herb": {"name_ru": "Целебная трава", "name_en": "Medicinal Herb", "desc_ru": "Основа для зелий и настоек.", "desc_en": "Base ingredient for potions.", "cat": 0, "stack": 40, "weight": 0.05, "rarity": 1},
	"iron_ore": {"name_ru": "Железная руда", "name_en": "Iron Ore", "desc_ru": "Плавится в слитки в печи.", "desc_en": "Smelted into ingots in a furnace.", "cat": 0, "stack": 40, "weight": 0.7, "rarity": 1},
	"iron_ingot": {"name_ru": "Железный слиток", "name_en": "Iron Ingot", "desc_ru": "Металл для прочного снаряжения.", "desc_en": "Metal for durable gear.", "cat": 1, "stack": 30, "weight": 0.8, "rarity": 1},
	"crystal": {"name_ru": "Осколок Эха", "name_en": "Echo Shard", "desc_ru": "Светящийся кристалл древней энергии.", "desc_en": "Glowing crystal of ancient energy.", "cat": 1, "stack": 25, "weight": 0.25, "rarity": 2},
	"clay": {"name_ru": "Глина", "name_en": "Clay", "desc_ru": "Нужна для печи и укрепления стен.", "desc_en": "Needed for furnaces and walls.", "cat": 0, "stack": 40, "weight": 0.4, "rarity": 0},
	"sand": {"name_ru": "Песок", "name_en": "Sand", "desc_ru": "Речной песок для ремесла.", "desc_en": "River sand for crafting.", "cat": 0, "stack": 40, "weight": 0.35, "rarity": 0},
	"hide": {"name_ru": "Шкура", "name_en": "Hide", "desc_ru": "Для одежды, брони и улучшения сумки.", "desc_en": "Used for armor and bag upgrades.", "cat": 0, "stack": 30, "weight": 0.3, "rarity": 1},
	"bone": {"name_ru": "Кость", "name_en": "Bone", "desc_ru": "Трофей с хищников.", "desc_en": "Trophy from predators.", "cat": 0, "stack": 30, "weight": 0.2, "rarity": 0},
	"spore": {"name_ru": "Болотная спора", "name_en": "Swamp Spore", "desc_ru": "Токсичный ингредиент из болот.", "desc_en": "Toxic reagent from the swamp.", "cat": 0, "stack": 25, "weight": 0.1, "rarity": 2},
	"rope": {"name_ru": "Верёвка", "name_en": "Rope", "desc_ru": "Прочная связка из волокон.", "desc_en": "Sturdy cord spun from fiber.", "cat": 1, "stack": 30, "weight": 0.15, "rarity": 0},
	"cloth": {"name_ru": "Ткань", "name_en": "Cloth", "desc_ru": "Мягкая ткань для бинтов и одежды.", "desc_en": "Soft cloth for bandages and clothing.", "cat": 1, "stack": 30, "weight": 0.12, "rarity": 0},
	"seeds": {"name_ru": "Семена ягод", "name_en": "Berry Seeds", "desc_ru": "Можно посадить на грядке.", "desc_en": "Can be planted in a farm plot.", "cat": 0, "stack": 40, "weight": 0.03, "rarity": 0},
	"ancient_core": {"name_ru": "Древнее ядро", "name_en": "Ancient Core", "desc_ru": "Источник энергии исчезнувшей цивилизации.", "desc_en": "Power source of the vanished civilization.", "cat": 9, "stack": 10, "weight": 0.6, "rarity": 3},

	# Food, Drinks & Potions
	"berries": {"name_ru": "Ягоды", "name_en": "Berries", "desc_ru": "Слегка утоляют голод и жажду.", "desc_en": "Lightly restores hunger and thirst.", "cat": 5, "stack": 30, "weight": 0.05, "rarity": 0, "hunger": 14, "thirst": 6, "hp": 3},
	"cooked_berries": {"name_ru": "Печёные ягоды", "name_en": "Roasted Berries", "desc_ru": "Тёплое и сытное лакомство.", "desc_en": "Warm and nourishing treat.", "cat": 5, "stack": 30, "weight": 0.05, "rarity": 0, "hunger": 26, "thirst": 4, "hp": 8, "temp": 0.8},
	"mushroom": {"name_ru": "Гриб", "name_en": "Mushroom", "desc_ru": "Сырой гриб. Лучше приготовить.", "desc_en": "Raw mushroom. Better when cooked.", "cat": 5, "stack": 25, "weight": 0.08, "rarity": 0, "hunger": 10, "hp": -2},
	"cooked_mushroom": {"name_ru": "Жареные грибы", "name_en": "Grilled Mushrooms", "desc_ru": "Ароматные и питательные.", "desc_en": "Savory and nutritious.", "cat": 5, "stack": 25, "weight": 0.08, "rarity": 0, "hunger": 28, "hp": 10, "stamina": 15},
	"raw_meat": {"name_ru": "Сырое мясо", "name_en": "Raw Meat", "desc_ru": "Лучше пожарить на костре.", "desc_en": "Better cooked over a campfire.", "cat": 5, "stack": 20, "weight": 0.3, "rarity": 0, "hunger": 12, "hp": -5},
	"cooked_meat": {"name_ru": "Жареное мясо", "name_en": "Cooked Meat", "desc_ru": "Отлично восстанавливает силы.", "desc_en": "Greatly restores strength.", "cat": 5, "stack": 20, "weight": 0.25, "rarity": 1, "hunger": 42, "hp": 18, "temp": 1.0},
	"raw_fish": {"name_ru": "Сырая рыба", "name_en": "Raw Fish", "desc_ru": "Свежий улов из реки.", "desc_en": "Fresh catch from the water.", "cat": 5, "stack": 20, "weight": 0.25, "rarity": 0, "hunger": 11, "thirst": 4},
	"cooked_fish": {"name_ru": "Жареная рыба", "name_en": "Cooked Fish", "desc_ru": "Вкусное блюдо у костра.", "desc_en": "Tasty campfire meal.", "cat": 5, "stack": 20, "weight": 0.2, "rarity": 1, "hunger": 36, "hp": 14, "stamina": 20},
	"stew": {"name_ru": "Лесное рагу", "name_en": "Forest Stew", "desc_ru": "Сытный обед, согревает в холод.", "desc_en": "Hearty stew that warms you up.", "cat": 5, "stack": 10, "weight": 0.4, "rarity": 2, "hunger": 58, "thirst": 25, "hp": 32, "temp": 2.4},
	"dirty_water": {"name_ru": "Грязная вода", "name_en": "Dirty Water", "desc_ru": "Нужно вскипятить на костре.", "desc_en": "Boil at a campfire first.", "cat": 6, "stack": 10, "weight": 0.35, "rarity": 0, "thirst": 18, "hp": -8},
	"clean_water": {"name_ru": "Чистая вода", "name_en": "Clean Water", "desc_ru": "Утоляет жажду без риска.", "desc_en": "Quenches thirst safely.", "cat": 6, "stack": 10, "weight": 0.35, "rarity": 0, "thirst": 38, "stamina": 12},
	"warm_tea": {"name_ru": "Травяной чай", "name_en": "Herbal Tea", "desc_ru": "Согревает и снимает усталость.", "desc_en": "Warms you and eases fatigue.", "cat": 6, "stack": 10, "weight": 0.3, "rarity": 1, "thirst": 35, "fatigue": -30, "temp": 2.8, "hp": 12},
	"heal_potion": {"name_ru": "Зелье здоровья", "name_en": "Health Potion", "desc_ru": "Быстро лечит раны.", "desc_en": "Quickly heals wounds.", "cat": 7, "stack": 10, "weight": 0.25, "rarity": 1, "hp": 55},
	"antidote": {"name_ru": "Противоядие", "name_en": "Antidote", "desc_ru": "Снимает отравление и кровотечение.", "desc_en": "Cures poison and bleeding.", "cat": 7, "stack": 10, "weight": 0.2, "rarity": 1, "cure": true, "hp": 15},
	"energy_elixir": {"name_ru": "Эликсир бодрости", "name_en": "Energy Elixir", "desc_ru": "Восполняет выносливость и снимает сонливость.", "desc_en": "Restores stamina and removes fatigue.", "cat": 7, "stack": 10, "weight": 0.2, "rarity": 2, "stamina": 100, "fatigue": -50},

	# Tools & Light
	"torch": {"name_ru": "Факел", "name_en": "Torch", "desc_ru": "Освещает ночь и согревает.", "desc_en": "Lights the night and warms you.", "cat": 2, "stack": 5, "weight": 0.3, "rarity": 0, "durability": 100, "tool_type": "torch", "light": true},
	"wood_axe": {"name_ru": "Деревянный топор", "name_en": "Wooden Axe", "desc_ru": "Ускоряет рубку деревьев.", "desc_en": "Speeds up chopping trees.", "cat": 2, "stack": 1, "weight": 1.1, "rarity": 0, "durability": 45, "tool_type": "axe", "power": 2},
	"stone_pickaxe": {"name_ru": "Каменная кирка", "name_en": "Stone Pickaxe", "desc_ru": "Добывает камень и руду.", "desc_en": "Mines stone and iron ore.", "cat": 2, "stack": 1, "weight": 1.3, "rarity": 0, "durability": 50, "tool_type": "pickaxe", "power": 2},
	"iron_axe": {"name_ru": "Железный топор", "name_en": "Iron Axe", "desc_ru": "Мощный инструмент лесоруба.", "desc_en": "Powerful logging tool.", "cat": 2, "stack": 1, "weight": 1.5, "rarity": 1, "durability": 110, "tool_type": "axe", "power": 4},
	"iron_pickaxe": {"name_ru": "Железная кирка", "name_en": "Iron Pickaxe", "desc_ru": "Добывает редкие кристаллы и руду.", "desc_en": "Mines rare crystals and ore.", "cat": 2, "stack": 1, "weight": 1.7, "rarity": 1, "durability": 115, "tool_type": "pickaxe", "power": 4},
	"fishing_rod": {"name_ru": "Удочка", "name_en": "Fishing Rod", "desc_ru": "Для рыбалки у воды.", "desc_en": "For fishing near water.", "cat": 2, "stack": 1, "weight": 0.7, "rarity": 0, "durability": 60, "tool_type": "rod", "power": 1},
	"bag_upgrade": {"name_ru": "Кожаная сумка", "name_en": "Leather Satchel", "desc_ru": "Используй, чтобы +8 слотов и +18 кг.", "desc_en": "Use for +8 slots and +18 kg.", "cat": 2, "stack": 1, "weight": 0.5, "rarity": 2, "bag_upgrade": true},

	# Weapons
	"stone_knife": {"name_ru": "Каменный нож", "name_en": "Stone Knife", "desc_ru": "Лёгкий и быстрый клинок.", "desc_en": "Light and quick blade.", "cat": 3, "stack": 1, "weight": 0.5, "rarity": 0, "durability": 60, "dmg": 12, "weapon_type": "melee", "range": 34.0, "stam_cost": 10.0},
	"wood_spear": {"name_ru": "Копьё", "name_en": "Wooden Spear", "desc_ru": "Увеличивает дистанцию удара.", "desc_en": "Longer melee reach.", "cat": 3, "stack": 1, "weight": 1.2, "rarity": 0, "durability": 65, "dmg": 17, "weapon_type": "melee", "range": 48.0, "stam_cost": 14.0},
	"iron_sword": {"name_ru": "Железный меч", "name_en": "Iron Sword", "desc_ru": "Надёжное оружие ближнего боя.", "desc_en": "Reliable melee weapon.", "cat": 3, "stack": 1, "weight": 1.6, "rarity": 1, "durability": 130, "dmg": 28, "weapon_type": "melee", "range": 42.0, "stam_cost": 15.0},
	"hunting_bow": {"name_ru": "Охотничий лук", "name_en": "Hunting Bow", "desc_ru": "Стреляет стрелами на дистанции.", "desc_en": "Fires arrows from afar.", "cat": 3, "stack": 1, "weight": 0.9, "rarity": 1, "durability": 90, "dmg": 22, "weapon_type": "ranged", "range": 175.0, "stam_cost": 14.0},
	"echo_staff": {"name_ru": "Посох Эха", "name_en": "Echo Staff", "desc_ru": "Выпускает импульс древней энергии.", "desc_en": "Fires an ancient energy bolt.", "cat": 3, "stack": 1, "weight": 1.1, "rarity": 3, "durability": 160, "dmg": 38, "weapon_type": "magic", "range": 190.0, "stam_cost": 18.0},

	# Armor
	"cloth_tunic": {"name_ru": "Простая одежда", "name_en": "Simple Tunic", "desc_ru": "Защита +4, немного греет.", "desc_en": "Armor +4, mild warmth.", "cat": 4, "stack": 1, "weight": 0.8, "rarity": 0, "armor": 4, "warmth": 2.5},
	"leather_armor": {"name_ru": "Кожаная броня", "name_en": "Leather Armor", "desc_ru": "Защита +10, тепло +4.", "desc_en": "Armor +10, warmth +4.", "cat": 4, "stack": 1, "weight": 1.6, "rarity": 1, "armor": 10, "warmth": 4.0},
	"fur_cloak": {"name_ru": "Меховой плащ", "name_en": "Fur Cloak", "desc_ru": "Защита +14, отлично держит тепло.", "desc_en": "Armor +14, great cold protection.", "cat": 4, "stack": 1, "weight": 1.8, "rarity": 2, "armor": 14, "warmth": 8.0},

	# Quest & Artifacts
	"relic_forest": {"name_ru": "Печать Рощи", "name_en": "Grove Seal", "desc_ru": "Артефакт Древнего Стража.", "desc_en": "Artifact of the Ancient Warden.", "cat": 9, "stack": 1, "weight": 0.3, "rarity": 3},
	"relic_swamp": {"name_ru": "Сердце Топи", "name_en": "Bog Heart", "desc_ru": "Артефакт Матриарха Болот.", "desc_en": "Artifact of the Bog Matriarch.", "cat": 9, "stack": 1, "weight": 0.3, "rarity": 3},
	"relic_echo": {"name_ru": "Призма Эха", "name_en": "Echo Prism", "desc_ru": "Ключ к тайне исчезнувшего мира.", "desc_en": "Key to the vanished world's secret.", "cat": 9, "stack": 1, "weight": 0.3, "rarity": 3},
}

const RECIPES: Array = [
	# Starter hand-craft
	{"id": "wood_axe", "out": "wood_axe", "qty": 1, "req": {"stick": 3, "stone": 2}, "station": "", "cat": "tools", "xp": 15},
	{"id": "stone_pickaxe", "out": "stone_pickaxe", "qty": 1, "req": {"stick": 3, "stone": 3}, "station": "", "cat": "tools", "xp": 15},
	{"id": "torch", "out": "torch", "qty": 1, "req": {"stick": 2, "fiber": 2}, "station": "", "cat": "tools", "xp": 10},
	{"id": "rope", "out": "rope", "qty": 1, "req": {"fiber": 3}, "station": "", "cat": "mat", "xp": 8},
	{"id": "cloth", "out": "cloth", "qty": 1, "req": {"fiber": 4}, "station": "", "cat": "mat", "xp": 10},
	{"id": "stone_knife", "out": "stone_knife", "qty": 1, "req": {"stick": 1, "stone": 2, "fiber": 1}, "station": "", "cat": "gear", "xp": 15},
	{"id": "wood_spear", "out": "wood_spear", "qty": 1, "req": {"wood": 2, "stick": 2, "rope": 1}, "station": "", "cat": "gear", "xp": 18},
	{"id": "cloth_tunic", "out": "cloth_tunic", "qty": 1, "req": {"cloth": 3, "rope": 1}, "station": "", "cat": "gear", "xp": 20},
	{"id": "fishing_rod", "out": "fishing_rod", "qty": 1, "req": {"stick": 3, "rope": 2}, "station": "", "cat": "tools", "xp": 18},
	{"id": "seeds", "out": "seeds", "qty": 2, "req": {"berries": 1}, "station": "", "cat": "mat", "xp": 6},

	# Campfire cooking
	{"id": "clean_water", "out": "clean_water", "qty": 1, "req": {"dirty_water": 1}, "station": "campfire", "cat": "food", "xp": 8},
	{"id": "cooked_berries", "out": "cooked_berries", "qty": 1, "req": {"berries": 2}, "station": "campfire", "cat": "food", "xp": 8},
	{"id": "cooked_mushroom", "out": "cooked_mushroom", "qty": 1, "req": {"mushroom": 2}, "station": "campfire", "cat": "food", "xp": 10},
	{"id": "cooked_meat", "out": "cooked_meat", "qty": 1, "req": {"raw_meat": 1}, "station": "campfire", "cat": "food", "xp": 12},
	{"id": "cooked_fish", "out": "cooked_fish", "qty": 1, "req": {"raw_fish": 1}, "station": "campfire", "cat": "food", "xp": 12},
	{"id": "stew", "out": "stew", "qty": 1, "req": {"cooked_meat": 1, "mushroom": 1, "berries": 1, "clean_water": 1}, "station": "campfire", "cat": "food", "xp": 25},
	{"id": "warm_tea", "out": "warm_tea", "qty": 1, "req": {"herb": 1, "clean_water": 1}, "station": "campfire", "cat": "food", "xp": 15},

	# Workbench & Furnace & Anvil
	{"id": "iron_ingot", "out": "iron_ingot", "qty": 1, "req": {"iron_ore": 2, "wood": 1}, "station": "furnace", "cat": "mat", "xp": 18},
	{"id": "iron_axe", "out": "iron_axe", "qty": 1, "req": {"iron_ingot": 3, "wood": 2}, "station": "anvil", "cat": "tools", "xp": 30},
	{"id": "iron_pickaxe", "out": "iron_pickaxe", "qty": 1, "req": {"iron_ingot": 3, "wood": 2}, "station": "anvil", "cat": "tools", "xp": 30},
	{"id": "iron_sword", "out": "iron_sword", "qty": 1, "req": {"iron_ingot": 4, "wood": 1, "rope": 1}, "station": "anvil", "cat": "gear", "xp": 36},
	{"id": "hunting_bow", "out": "hunting_bow", "qty": 1, "req": {"wood": 3, "rope": 3, "bone": 1}, "station": "workbench", "cat": "gear", "xp": 28},
	{"id": "leather_armor", "out": "leather_armor", "qty": 1, "req": {"hide": 4, "rope": 2}, "station": "workbench", "cat": "gear", "xp": 32},
	{"id": "fur_cloak", "out": "fur_cloak", "qty": 1, "req": {"hide": 6, "cloth": 3, "crystal": 1}, "station": "workbench", "cat": "gear", "xp": 45},
	{"id": "bag_upgrade", "out": "bag_upgrade", "qty": 1, "req": {"hide": 3, "rope": 2, "cloth": 2}, "station": "workbench", "cat": "tools", "xp": 35},
	{"id": "echo_staff", "out": "echo_staff", "qty": 1, "req": {"ancient_core": 1, "crystal": 4, "wood": 3}, "station": "alchemy", "cat": "gear", "xp": 75},

	# Alchemy
	{"id": "heal_potion", "out": "heal_potion", "qty": 1, "req": {"herb": 2, "clean_water": 1}, "station": "alchemy", "cat": "food", "xp": 20},
	{"id": "antidote", "out": "antidote", "qty": 1, "req": {"herb": 2, "spore": 1, "clean_water": 1}, "station": "alchemy", "cat": "food", "xp": 24},
	{"id": "energy_elixir", "out": "energy_elixir", "qty": 1, "req": {"herb": 2, "berries": 2, "crystal": 1}, "station": "alchemy", "cat": "food", "xp": 30},
]

const BUILDINGS: Dictionary = {
	"foundation": {"name_ru": "Фундамент", "name_en": "Foundation", "req": {"wood": 3}, "hp": 120, "solid": false, "shelter": true},
	"wood_wall": {"name_ru": "Дерев. стена", "name_en": "Wood Wall", "req": {"wood": 4}, "hp": 150, "solid": true, "shelter": true},
	"stone_wall": {"name_ru": "Камен. стена", "name_en": "Stone Wall", "req": {"stone": 4, "clay": 1}, "hp": 320, "solid": true, "shelter": true},
	"door": {"name_ru": "Дверь", "name_en": "Door", "req": {"wood": 3, "rope": 1}, "hp": 130, "solid": false, "shelter": true},
	"fence": {"name_ru": "Забор", "name_en": "Fence", "req": {"stick": 3, "wood": 1}, "hp": 90, "solid": true, "shelter": false},
	"campfire": {"name_ru": "Костёр", "name_en": "Campfire", "req": {"wood": 3, "stone": 3}, "hp": 80, "solid": true, "station": "campfire", "light": true, "warmth": true},
	"torch": {"name_ru": "Светильник", "name_en": "Lantern Post", "req": {"stick": 2, "fiber": 2}, "hp": 50, "solid": false, "light": true, "warmth": true},
	"chest": {"name_ru": "Сундук", "name_en": "Chest", "req": {"wood": 5, "rope": 1}, "hp": 120, "solid": true, "storage": true},
	"bed": {"name_ru": "Кровать", "name_en": "Bed", "req": {"wood": 4, "cloth": 2}, "hp": 100, "solid": true, "sleep": true},
	"workbench": {"name_ru": "Верстак", "name_en": "Workbench", "req": {"wood": 6, "stone": 2}, "hp": 140, "solid": true, "station": "workbench"},
	"furnace": {"name_ru": "Печь", "name_en": "Furnace", "req": {"stone": 6, "clay": 3}, "hp": 220, "solid": true, "station": "furnace", "light": true, "warmth": true},
	"anvil": {"name_ru": "Наковальня", "name_en": "Anvil", "req": {"iron_ingot": 4, "stone": 3}, "hp": 260, "solid": true, "station": "anvil"},
	"alchemy": {"name_ru": "Алхим. стол", "name_en": "Alchemy Table", "req": {"wood": 4, "crystal": 2, "stone": 2}, "hp": 140, "solid": true, "station": "alchemy"},
	"farm_plot": {"name_ru": "Грядка", "name_en": "Farm Plot", "req": {"wood": 2, "clay": 1}, "hp": 60, "solid": false, "farm": true},
}

const ENEMIES: Dictionary = {
	"rabbit": {"name_ru": "Кролик", "name_en": "Rabbit", "hp": 22, "dmg": 0, "speed": 64.0, "xp": 8, "peaceful": true, "loot": {"raw_meat": 1, "hide": 1}},
	"deer": {"name_ru": "Олень", "name_en": "Deer", "hp": 45, "dmg": 0, "speed": 72.0, "xp": 18, "peaceful": true, "loot": {"raw_meat": 2, "hide": 2}},
	"slime": {"name_ru": "Мшистый слизень", "name_en": "Moss Slime", "hp": 36, "dmg": 7, "speed": 34.0, "xp": 18, "loot": {"fiber": 2, "herb": 1}},
	"beetle": {"name_ru": "Луговой жук", "name_en": "Meadow Beetle", "hp": 42, "dmg": 9, "speed": 42.0, "xp": 22, "loot": {"fiber": 2, "bone": 1}},
	"wolf": {"name_ru": "Лесной волк", "name_en": "Forest Wolf", "hp": 68, "dmg": 14, "speed": 58.0, "xp": 35, "loot": {"raw_meat": 2, "hide": 2, "bone": 1}},
	"spore": {"name_ru": "Споровик", "name_en": "Spore Creeper", "hp": 60, "dmg": 12, "speed": 36.0, "xp": 36, "poison": true, "loot": {"spore": 2, "mushroom": 1}},
	"frog": {"name_ru": "Болотная жаба", "name_en": "Bog Frog", "hp": 72, "dmg": 15, "speed": 46.0, "xp": 40, "poison": true, "loot": {"raw_meat": 1, "spore": 2}},
	"golem": {"name_ru": "Каменный голем", "name_en": "Stone Golem", "hp": 115, "dmg": 22, "speed": 30.0, "xp": 60, "loot": {"stone": 4, "iron_ore": 2, "crystal": 1}},
	"boar": {"name_ru": "Морозный кабан", "name_en": "Frost Boar", "hp": 92, "dmg": 19, "speed": 56.0, "xp": 52, "loot": {"raw_meat": 3, "hide": 2, "bone": 1}},
	"sentinel": {"name_ru": "Страж руин", "name_en": "Ruin Sentinel", "hp": 125, "dmg": 24, "speed": 44.0, "xp": 72, "ranged": true, "loot": {"crystal": 2, "iron_ingot": 1, "ancient_core": 1}},

	# 3 Unique Multi-Phase Bosses
	"boss_warden": {"name_ru": "Древний Страж", "name_en": "Ancient Warden", "hp": 320, "dmg": 22, "speed": 42.0, "xp": 220, "boss": true, "loot": {"relic_forest": 1, "ancient_core": 1, "crystal": 3}},
	"boss_matriarch": {"name_ru": "Матриарх Болот", "name_en": "Bog Matriarch", "hp": 410, "dmg": 26, "speed": 38.0, "xp": 280, "boss": true, "poison": true, "ranged": true, "loot": {"relic_swamp": 1, "spore": 5, "crystal": 4}},
	"boss_echo": {"name_ru": "Конструкт Эха", "name_en": "Echo Construct", "hp": 520, "dmg": 30, "speed": 46.0, "xp": 400, "boss": true, "ranged": true, "loot": {"relic_echo": 1, "ancient_core": 2, "crystal": 6}},
}

const QUESTS: Dictionary = {
	"q_first_gather": {"title_ru": "Первые находки", "title_en": "First Finds", "desc_ru": "Собери ветки или камни возле руин (3 шт.).", "desc_en": "Gather sticks or stones near the ruins (3).", "goal_type": "gather", "target": "stick", "count": 3, "xp": 25, "reward_items": {"berries": 4}, "start_active": true, "unlocks": ["q_first_tool", "q_berries"]},
	"q_berries": {"title_ru": "Запас еды", "title_en": "Food Supply", "desc_ru": "Собери лесные ягоды (4 шт.).", "desc_en": "Gather wild berries (4).", "goal_type": "gather", "target": "berries", "count": 4, "xp": 25, "reward_items": {"clean_water": 2}, "start_active": false, "unlocks": ["q_cook_meal"]},
	"q_first_tool": {"title_ru": "Первый инструмент", "title_en": "First Tool", "desc_ru": "Создай деревянный топор в меню Крафта.", "desc_en": "Craft a Wooden Axe in the Craft menu.", "goal_type": "craft", "target": "wood_axe", "count": 1, "xp": 35, "reward_items": {"stone": 4}, "start_active": false, "unlocks": ["q_chop_wood", "q_pickaxe"]},
	"q_pickaxe": {"title_ru": "Каменное ремесло", "title_en": "Stone Craft", "desc_ru": "Создай каменную кирку.", "desc_en": "Craft a Stone Pickaxe.", "goal_type": "craft", "target": "stone_pickaxe", "count": 1, "xp": 35, "reward_items": {"fiber": 4}, "start_active": false, "unlocks": ["q_mine_ore"]},
	"q_chop_wood": {"title_ru": "Подготовка к ночи", "title_en": "Preparing for Night", "desc_ru": "Наруби древесины (5 шт.).", "desc_en": "Chop wood (5).", "goal_type": "gather", "target": "wood", "count": 5, "xp": 35, "reward_items": {"torch": 1}, "start_active": false, "unlocks": ["q_build_fire"]},
	"q_build_fire": {"title_ru": "Огонь надежды", "title_en": "Fire of Hope", "desc_ru": "Построй костёр в режиме Стройка.", "desc_en": "Build a campfire in Build mode.", "goal_type": "build", "target": "campfire", "count": 1, "xp": 50, "reward_items": {"raw_meat": 2}, "start_active": false, "unlocks": ["q_build_bench", "q_build_bed"]},
	"q_cook_meal": {"title_ru": "Горячий ужин", "title_en": "Warm Meal", "desc_ru": "Приготовь печёные ягоды у костра.", "desc_en": "Cook Roasted Berries at a campfire.", "goal_type": "craft", "target": "cooked_berries", "count": 1, "xp": 35, "reward_items": {"herb": 2}, "start_active": false, "unlocks": ["q_fishing"]},
	"q_build_bench": {"title_ru": "Мастерская", "title_en": "Workshop", "desc_ru": "Построй верстак.", "desc_en": "Build a Workbench.", "goal_type": "build", "target": "workbench", "count": 1, "xp": 60, "reward_items": {"rope": 2, "hide": 2}, "start_active": false, "unlocks": ["q_chest", "q_talk_npc"]},
	"q_build_bed": {"title_ru": "Безопасное убежище", "title_en": "Safe Shelter", "desc_ru": "Построй кровать для отдыха и возрождения.", "desc_en": "Build a Bed for rest and respawn.", "goal_type": "build", "target": "bed", "count": 1, "xp": 60, "reward_items": {"cloth": 2}, "start_active": false, "unlocks": []},
	"q_chest": {"title_ru": "Склад припасов", "title_en": "Supply Storage", "desc_ru": "Построй деревянный сундук.", "desc_en": "Build a Wooden Chest.", "goal_type": "build", "target": "chest", "count": 1, "xp": 50, "reward_items": {"iron_ore": 3}, "start_active": false, "unlocks": ["q_furnace"]},
	"q_mine_ore": {"title_ru": "Путь к металлу", "title_en": "Path to Metal", "desc_ru": "Добудь железную руду в горах (4 шт.).", "desc_en": "Mine iron ore in the mountains (4).", "goal_type": "gather", "target": "iron_ore", "count": 4, "xp": 65, "reward_items": {"clay": 4}, "start_active": false, "unlocks": []},
	"q_furnace": {"title_ru": "Горн кузнеца", "title_en": "Smith's Furnace", "desc_ru": "Построй печь и переплавь слиток.", "desc_en": "Build a Furnace.", "goal_type": "build", "target": "furnace", "count": 1, "xp": 75, "reward_items": {"iron_ingot": 2}, "start_active": false, "unlocks": ["q_boss_forest"]},
	"q_fishing": {"title_ru": "Тихая рыбалка", "title_en": "Quiet Fishing", "desc_ru": "Поймай рыбу удочкой у берега.", "desc_en": "Catch a fish with a rod by water.", "goal_type": "gather", "target": "raw_fish", "count": 1, "xp": 45, "reward_items": {"clean_water": 2}, "start_active": false, "unlocks": ["q_hunt_wolf"]},
	"q_hunt_wolf": {"title_ru": "Охота в лесу", "title_en": "Forest Hunt", "desc_ru": "Победи 3 существ в окрестностях.", "desc_en": "Defeat 3 creatures nearby.", "goal_type": "kill", "target": "*", "count": 3, "xp": 75, "reward_items": {"heal_potion": 1, "hide": 2}, "start_active": false, "unlocks": ["q_find_note"]},
	"q_talk_npc": {"title_ru": "Одинокий путник", "title_en": "Lone Traveler", "desc_ru": "Поговори с выжившим у лагеря к востоку.", "desc_en": "Talk to the survivor east of the ruins.", "goal_type": "talk", "target": "survivor", "count": 1, "xp": 55, "reward_items": {"stew": 1}, "start_active": true, "unlocks": ["q_find_note"]},
	"q_find_note": {"title_ru": "Забытые записи", "title_en": "Forgotten Notes", "desc_ru": "Найди и прочитай 2 древние записки.", "desc_en": "Find and read 2 ancient notes.", "goal_type": "note", "target": "*", "count": 2, "xp": 80, "reward_items": {"crystal": 2}, "start_active": false, "unlocks": ["q_boss_swamp"]},
	"q_boss_forest": {"title_ru": "Страж Рощи", "title_en": "Warden of the Grove", "desc_ru": "Войди в Святилище Рощи (север) и победи Стража.", "desc_en": "Enter the Grove Shrine (north) and defeat the Warden.", "goal_type": "boss", "target": "boss_warden", "count": 1, "xp": 180, "reward_items": {"heal_potion": 2, "crystal": 3}, "start_active": false, "unlocks": ["q_boss_swamp"]},
	"q_boss_swamp": {"title_ru": "Шёпот Топи", "title_en": "Whisper of the Bog", "desc_ru": "Победи Матриарха Болот в южном святилище.", "desc_en": "Defeat the Bog Matriarch in the south shrine.", "goal_type": "boss", "target": "boss_matriarch", "count": 1, "xp": 240, "reward_items": {"antidote": 2, "ancient_core": 1}, "start_active": false, "unlocks": ["q_boss_echo"]},
	"q_boss_echo": {"title_ru": "Эхо Забытого Мира", "title_en": "Echo of the Forgotten World", "desc_ru": "Победи Конструкт Эха в западных пустошах.", "desc_en": "Defeat the Echo Construct in the western wastes.", "goal_type": "boss", "target": "boss_echo", "count": 1, "xp": 400, "reward_items": {"energy_elixir": 2}, "start_active": false, "unlocks": []},
}

const LORE_NOTES: Array = [
	{"id": "note_1", "title_ru": "Запись у арки #1", "title_en": "Arch Note #1", "text_ru": "«Колонны ещё гудят на рассвете. Если ты проснулся здесь — иди к свету костра. Эхо помнит тех, кто слушает.»", "text_en": "'The pillars still hum at dawn. If you woke here, follow the firelight. The Echo remembers those who listen.'"},
	{"id": "note_2", "title_ru": "Дневник смотрителя #2", "title_en": "Keeper's Log #2", "text_ru": "«Три печати удерживали ядро города. Когда небо треснуло, Стражи закрыли святилища и обратили свою силу против чужаков.»", "text_en": "'Three seals held the city core. When the sky fractured, the Wardens sealed the shrines and turned against strangers.'"},
	{"id": "note_3", "title_ru": "Письмо из болот #3", "title_en": "Bog Letter #3", "text_ru": "«Вода на юге отравлена спорами. Но кристаллы там ярче звёзд. Варите противоядие, прежде чем спуститься к алтарю.»", "text_en": "'South waters are tainted with spores. Yet the crystals shine brighter than stars. Brew antidote before entering the altar.'"},
	{"id": "note_4", "title_ru": "Последнее эхо #4", "title_en": "Final Echo #4", "text_ru": "«Цивилизация не погибла — она ушла в сон внутри кристаллов. Ты носишь искру, способную снова зажечь маяк.»", "text_en": "'The civilization did not perish—it fell asleep inside the crystals. You carry the spark to relight the beacon.'"},
]

const PERKS: Array = [
	{"id": "keen_gatherer", "name_ru": "Зоркий собиратель", "name_en": "Keen Gatherer", "desc_ru": "+25% шанс бонусного ресурса", "desc_en": "+25% bonus harvest chance", "cost": 1},
	{"id": "pack_mule", "name_ru": "Походный рюкзак", "name_en": "Pack Mule", "desc_ru": "+4 слота и +12 кг веса", "desc_en": "+4 slots & +12 kg carry weight", "cost": 1},
	{"id": "warm_blood", "name_ru": "Стойкость", "name_en": "Cold Resilience", "desc_ru": "-40% потеря тепла и голода", "desc_en": "-40% cold and hunger drain", "cost": 1},
	{"id": "swift_step", "name_ru": "Лёгкий шаг", "name_en": "Swift Step", "desc_ru": "+12% скорость и дешевле рывок", "desc_en": "+12% speed & cheaper dodge", "cost": 1},
	{"id": "heavy_strike", "name_ru": "Точный удар", "name_en": "Precision Strike", "desc_ru": "+20% шанс крита и +20% урон", "desc_en": "+20% crit chance & +20% dmg", "cost": 2},
	{"id": "master_builder", "name_ru": "Зодчий", "name_en": "Master Builder", "desc_ru": "+40% прочность построек", "desc_en": "+40% structure durability", "cost": 1},
	{"id": "alchemist", "name_ru": "Мудрый алхимик", "name_en": "Wise Alchemist", "desc_ru": "+35% эффект еды и зелий", "desc_en": "+35% food & potion potency", "cost": 2},
]

const STRINGS: Dictionary = {
	"game_title": {"ru": "Эхо забытого мира", "en": "Echoes of the Forgotten World"},
	"game_sub": {"ru": "2D Survival RPG", "en": "2D Survival RPG"},
	"new_game": {"ru": "Новое приключение", "en": "New Adventure"},
	"continue_game": {"ru": "Продолжить", "en": "Continue"},
	"load_slot": {"ru": "Сохранения", "en": "Save Slots"},
	"settings": {"ru": "Настройки", "en": "Settings"},
	"quit": {"ru": "Выход", "en": "Quit"},
	"back": {"ru": "Назад", "en": "Back"},
	"close": {"ru": "Закрыть", "en": "Close"},
	"cancel": {"ru": "Отмена", "en": "Cancel"},
	"confirm": {"ru": "ОК", "en": "OK"},
	"save": {"ru": "Сохранить", "en": "Save"},
	"resume": {"ru": "Продолжить", "en": "Resume"},
	"main_menu": {"ru": "Главное меню", "en": "Main Menu"},
	"pause": {"ru": "Пауза", "en": "Pause"},
	"slot_empty": {"ru": "Пусто", "en": "Empty"},
	"start": {"ru": "Начать", "en": "Start"},
	"diff_0": {"ru": "Спокойный", "en": "Calm"},
	"diff_1": {"ru": "Обычный", "en": "Normal"},
	"diff_2": {"ru": "Сложный", "en": "Hard"},
	"diff_3": {"ru": "Свой", "en": "Custom"},
	"inv": {"ru": "Сумка", "en": "Bag"},
	"craft": {"ru": "Крафт", "en": "Craft"},
	"build": {"ru": "Стройка", "en": "Build"},
	"map": {"ru": "Карта", "en": "Map"},
	"quests": {"ru": "Задания", "en": "Quests"},
	"skills": {"ru": "Навыки", "en": "Skills"},
	"use": {"ru": "Исп.", "en": "Use"},
	"equip": {"ru": "Надеть", "en": "Equip"},
	"drop": {"ru": "Бросить", "en": "Drop"},
	"sort": {"ru": "Сорт.", "en": "Sort"},
	"store": {"ru": "В сундук", "en": "Store"},
	"take": {"ru": "Взять", "en": "Take"},
	"attack": {"ru": "Удар", "en": "Hit"},
	"heavy": {"ru": "Сильн.", "en": "Heavy"},
	"dodge": {"ru": "Рывок", "en": "Dodge"},
	"interact": {"ru": "Действ.", "en": "Act"},
	"place": {"ru": "Пост.", "en": "Place"},
	"remove": {"ru": "Снос", "en": "Clear"},
	"rotate": {"ru": "Повор.", "en": "Rot"},
	"day": {"ru": "День", "en": "Day"},
	"muted": {"ru": "Без звука", "en": "Muted"},
	"vol_music": {"ru": "Музыка", "en": "Music"},
	"vol_ambient": {"ru": "Атмосфера", "en": "Ambient"},
	"vol_sfx": {"ru": "Эффекты", "en": "SFX"},
	"vol_ui": {"ru": "Интерфейс", "en": "UI"},
	"auto_pickup": {"ru": "Автоподбор", "en": "Auto-pickup"},
	"low_perf": {"ru": "Лёгкий режим", "en": "Low-perf mode"},
	"vibration": {"ru": "Вибрация", "en": "Vibration"},
	"joy_size": {"ru": "Размер джойстика", "en": "Joystick size"},
	"joy_alpha": {"ru": "Прозрачность", "en": "Opacity"},
	"language": {"ru": "Язык", "en": "Language"},
	"respawn": {"ru": "Возродиться", "en": "Respawn"},
	"you_died": {"ru": "Вы погибли", "en": "You Died"},
	"tool_broken": {"ru": "Сломалось: {item}", "en": "Broken: {item}"},
	"level_up_msg": {"ru": "Новый уровень: {lvl}!", "en": "Level Up: {lvl}!"},
	"skill_up_msg": {"ru": "{skill}: ур. {lvl}", "en": "{skill}: Lv.{lvl}"},
	"quest_done_msg": {"ru": "Задание готово: {name}", "en": "Quest Done: {name}"},
	"saved_ok": {"ru": "Игра сохранена", "en": "Game saved"},
	"skill_survival": {"ru": "Выживание", "en": "Survival"},
	"skill_gathering": {"ru": "Добыча", "en": "Gathering"},
	"skill_building": {"ru": "Строительство", "en": "Building"},
	"skill_melee": {"ru": "Ближний бой", "en": "Melee"},
	"skill_ranged": {"ru": "Лук и магия", "en": "Ranged/Magic"},
	"skill_alchemy": {"ru": "Алхимия", "en": "Alchemy"},
	"biome_0": {"ru": "Зелёный лес", "en": "Green Forest"},
	"biome_1": {"ru": "Луга", "en": "Meadow"},
	"biome_2": {"ru": "Болота", "en": "Swamp"},
	"biome_3": {"ru": "Горы", "en": "Mountains"},
	"biome_4": {"ru": "Снега", "en": "Snowlands"},
	"biome_5": {"ru": "Пустоши", "en": "Wastelands"},
	"biome_6": {"ru": "Святилище", "en": "Sanctum"},
	"weather_0": {"ru": "Ясно", "en": "Clear"},
	"weather_1": {"ru": "Облачно", "en": "Cloudy"},
	"weather_2": {"ru": "Дождь", "en": "Rain"},
	"weather_3": {"ru": "Гроза", "en": "Storm"},
	"weather_4": {"ru": "Туман", "en": "Fog"},
	"weather_5": {"ru": "Снег", "en": "Snow"},
	"weather_6": {"ru": "Ветер", "en": "Wind"},
}

func get_text(key: String, lang: String = "ru") -> String:
	var entry: Dictionary = STRINGS.get(key, {})
	if entry.is_empty():
		return key
	return str(entry.get(lang, entry.get("ru", key)))

func get_item(item_id: String) -> Dictionary:
	return ITEMS.get(item_id, {})

func get_item_name(item_id: String, lang: String = "ru") -> String:
	var d: Dictionary = get_item(item_id)
	return str(d.get("name_" + lang, d.get("name_ru", item_id)))

func get_item_desc(item_id: String, lang: String = "ru") -> String:
	var d: Dictionary = get_item(item_id)
	return str(d.get("desc_" + lang, d.get("desc_ru", "")))

func get_building_name(b_id: String, lang: String = "ru") -> String:
	var d: Dictionary = BUILDINGS.get(b_id, {})
	return str(d.get("name_" + lang, d.get("name_ru", b_id)))

func get_enemy_name(e_id: String, lang: String = "ru") -> String:
	var d: Dictionary = ENEMIES.get(e_id, {})
	return str(d.get("name_" + lang, d.get("name_ru", e_id)))

func get_quest_title(q_id: String, lang: String = "ru") -> String:
	var d: Dictionary = QUESTS.get(q_id, {})
	return str(d.get("title_" + lang, d.get("title_ru", q_id)))

func get_quest_desc(q_id: String, lang: String = "ru") -> String:
	var d: Dictionary = QUESTS.get(q_id, {})
	return str(d.get("desc_" + lang, d.get("desc_ru", "")))
