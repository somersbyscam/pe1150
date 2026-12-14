import api
import game/components/componentstypes

proc particleTypeFromString(T: typedesc[GlobalScope], name: string): ParticleType {.impl: "componentparsing_particleTypeFromString".} =
  case Util.toLower(name)
  of "food": ParticleType(44)
  of "bubble": ParticleType(1)
  of "explode": ParticleType(5)
  of "evaporation": ParticleType(6)
  of "lava": ParticleType(8)
  of "crit": ParticleType(2)
  of "waterwake": ParticleType(22)
  of "snowballpoof": ParticleType(13)
  of "smoke": ParticleType(4)
  of "largesmoke": ParticleType(9)
  of "reddust": ParticleType(10)
  of "heart": ParticleType(17)
  of "iconcrack": ParticleType(12)
  of "largeexplode": ParticleType(14)
  of "hugeexplosion": ParticleType(15)
  of "totem": ParticleType(43)
  of "watersplash": ParticleType(21)
  of "driplava": ParticleType(24)
  of "mobflame": ParticleType(16)
  of "carrotboost": ParticleType(38)
  of "terrain": ParticleType(18)
  of "townaura": ParticleType(19)
  of "dragonbreath": ParticleType(41)
  of "portal": ParticleType(20)
  of "trackingemitter": ParticleType(35)
  of "dripwater": ParticleType(23)
  of "flame": ParticleType(7)
  of "mobspell": ParticleType(26)
  of "fallingdust": ParticleType(25)
  of "note": ParticleType(36)
  of "mobspellinstantaneous": ParticleType(28)
  of "ink": ParticleType(29)
  of "mobspellambient": ParticleType(27)
  of "witchspell": ParticleType(37)
  of "slime": ParticleType(30)
  of "villagerangry": ParticleType(32)
  of "villagerhappy": ParticleType(33)
  of "none": ParticleType(0)
  of "enchantingtable": ParticleType(34)
  of "rainsplash": ParticleType(31)
  of "spit": ParticleType(42)
  else: ParticleType(0)

func controlFlagFromName(name: string): int32 =
  case name
  of "move": 1
  of "look": 2
  of "jump": 4
  else: 0

proc controlFlagsFromArr(T: typedesc[GlobalScope], json: JsonValue): int32 {.impl: "componentparsing_controlFlagsFromArr".} =
  for v in json:
    result = result or controlFlagFromName(v.asString(""))

proc entityCategoryFromString(T: typedesc[GlobalScope], name: string): int32 {.impl: "componentparsing_entityCategoryFromString".} =
  if name.len == 0:
    return 0

  case Util.toLower(name)
  of "None": 0
  of "Player": 1
  of "Mob": 2
  of "Monster": 4
  of "Humandoid": 8
  of "Animal": 0x10
  of "Water": 0x20
  of "Pathable": 0x40
  of "Tamable": 0x80
  of "Ridable": 0x100
  of "Item": 0x400
  of "Ambient": 0x800
  of "Villager": 0x1000
  of "Arthropod": 0x2000
  of "Undead": 0x4000
  of "Zombie": 0x8000
  of "Minecart": 0x10000
  of "Boat": 0x20000
  of "BoatRideable": 0x20100
  of "MinecartRidable": 0x10100
  of "HumanoidMonster": 0xc
  of "WaterAnimal": 0x30
  of "TamableAnimal": 0x90
  of "UndeadMob": 0x4004
  of "ZombieMonster": 0x8004
  else: 0

proc entityCategoriesFromString(T: typedesc[GlobalScope], text: string): int32 {.impl: "componentparsing_entityCategoriesFromString".} =
  if text.len == 0:
    return 0
  let tokens = Token.tokenize(text)
  for t in tokens:
    result = result or GlobalScope.entityCategoryFromString(t.getText(""))

proc spellShapeFromString(T: typedesc[GlobalScope], name: string): int32 {.impl: "componentparsing_spellShapeFromString".} =
  if name == "circle": 0
  elif name == "line": 1
  else: 2

proc spellTargetFromString(T: typedesc[GlobalScope], name: string): int32 {.impl: "componentparsing_spellTargetFromString".} =
  if name == "target": 1
  elif name == "self": 0
  else: 2

proc soundEventFromString(T: typedesc[GlobalScope], name: string): LevelSoundEvent {.impl: "componentparsing_soundEventFromString".} =
  let v = case Util.toLower(name)
    of "item.use.on": 0
    of "hit": 1
    of "step": 2
    of "jump": 3
    of "break": 4
    of "place": 5
    of "heavy.step": 6
    of "gallop": 7
    of "fall": 8
    of "hurt": 16
    of "hurt.in.water": 17
    of "death": 13
    of "death.in.water": 14
    of "death.to.zombie": 15
    of "ambient": 9
    of "ambient.baby": 10
    of "ambient.in.water": 11
    of "breathe": 12
    of "mad": 18
    of "boost": 19
    of "bow": 20
    of "squish.big": 21
    of "squish.small": 22
    of "fall.big": 23
    of "fall.small": 24
    of "splash": 25
    of "fizz": 26
    of "flap": 27
    of "swim": 28
    of "drink": 29
    of "eat": 30
    of "takeoff": 31
    of "shake": 32
    of "plop": 33
    of "land": 34
    of "saddle": 35
    of "armor": 36
    of "add.chest": 37
    of "throw": 38
    of "attack": 39
    of "attack.nodamage": 40
    of "warn": 41
    of "shear": 42
    of "milk": 43
    of "thunder": 44
    of "explode": 45
    of "fire": 46
    of "ignite": 47
    of "fuse": 48
    of "stare": 49
    of "spawn": 50
    of "shoot": 51
    of "break.block": 52
    of "remedy": 53
    of "unfect": 54
    of "levelup": 55
    of "bow.hit": 56
    of "bullet.hit": 57
    of "extinguish.fire": 58
    of "item.fizz": 59
    of "chest.open": 60
    of "chest.closed": 61
    of "shulkerbox.open": 62
    of "shulkerbox.closed": 63
    of "power.on": 64
    of "power.off": 65
    of "attach": 66
    of "detach": 67
    of "deny": 68
    of "tripod": 69
    of "pop": 70
    of "drop.slot": 71
    of "note": 72
    of "thorns": 73
    of "piston.in": 74
    of "piston.out": 75
    of "portal": 76
    of "water": 77
    of "lava.pop": 78
    of "lava": 79
    of "burp": 80
    of "bucket.fill.water": 81
    of "bucket.empty.water": 83
    of "bucket.fill.lava": 82
    of "bucket.empty.lava": 84
    of "guardian.flop": 85
    of "elderguardian.curse": 86
    of "teleport": 89
    of "shulker.open": 90
    of "shulker.close": 91
    of "mob.warning": 87
    of "mob.warning.baby": 88
    of "haggle": 92
    of "haggle.yes": 93
    of "haggle.no": 94
    of "haggle.idle": 95
    of "chorusgrow": 96
    of "chorusdeath": 97
    of "glass": 98
    of "cast.spell": 99
    of "prepare.attack": 100
    of "prepare.summon": 101
    of "prepare.wololo": 102
    of "fang": 103
    of "charge": 104
    of "camera.take_picture": 105
    of "default": 106
    of "undefined": 107
    else: 107
  LevelSoundEvent(v)
