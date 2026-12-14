import api

proc spawnHorseHerd(T: typedesc[MobSpawnUtils], mobs: var seq[Mob], random: var Random) {.impl: "mobspawnutils_spawnHorseHerd".} =
  if mobs.len == 0:
    return
  let variant = random.genrand_int32()
  for mob in mobs:
    if mob != nil and mob.hasType(EntityType(0x205317)):
      let marking = random.genrand_int32()
      mob.setVariant(int32(variant mod 7))
      mob.setMarkVariant(int32(marking mod 5))

proc spawnPolarBearHerd(T: typedesc[MobSpawnUtils], mobs: var seq[Mob], random: var Random) {.impl: "mobspawnutils_spawnPolarBearHerd".} =
  for i in 1 ..< mobs.len:
    let mob = mobs[i]
    if mob != nil and not mob.isBaby():
      mob.removeDefinitionGroup("minecraft:adult")
      mob.removeDefinitionGroup("minecraft:adult_wild")
      mob.addDefinitionGroup("minecraft:baby")
      mob.addDefinitionGroup("minecraft:baby_wild")

proc spawnZombie(T: typedesc[MobSpawnUtils], random: var Random): EntityDefinitionIdentifier {.impl: "mobspawnutils_spawnZombie".} =
  let roll = random.genrand_int32()
  initEntityDefinitionIdentifier(EntityType(if roll mod 5 == 0: 0x30b2c else: 0x30b20))
