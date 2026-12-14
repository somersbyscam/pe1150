import api

proc categoryID(T: typedesc[MobSpawnInfo], entityType: EntityType): int32 {.impl: "mobspawninfo_categoryID".} =
  case int32(entityType)
  of 0x30f: 3
  of 0xb00: 1
  of 0x1300: 0
  of 0x2300: 2
  of 0x8100: 4
  else: -1
