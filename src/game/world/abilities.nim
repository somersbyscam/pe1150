import api

proc construct(self: var Abilities) {.impl: "abilities_construct".} =
  self.permissions = create(PermissionsHandler)
  construct(self.permissions[])
  self.abilities = initHashMap[string, Ability](10)
  self.registerAbilities()

proc registerAbilities(self: var Abilities) {.impl: "abilities_registerAbilities".} =
  self.abilities.mgetOrPut(Abilities.INVULNERABLE, Ability()) = initAbility(false, AbilityOptions(0))
  self.abilities.mgetOrPut(Abilities.FLYING, Ability()) = initAbility(false, AbilityOptions(0))
  self.abilities.mgetOrPut(Abilities.MAYFLY, Ability()) = initAbility(false, AbilityOptions(2))
  self.abilities.mgetOrPut(Abilities.INSTABUILD, Ability()) = initAbility(false, AbilityOptions(0))
  self.abilities.mgetOrPut(Abilities.LIGHTNING, Ability()) = initAbility(false, AbilityOptions(0))
  self.abilities.mgetOrPut(Abilities.FLYSPEED, Ability()) = initAbility(0.05'f32, AbilityOptions(0))
  self.abilities.mgetOrPut(Abilities.WALKSPEED, Ability()) = initAbility(0.1'f32, AbilityOptions(0))
  self.abilities.mgetOrPut(Abilities.MUTED, Ability()) = initAbility(false, AbilityOptions(3))
  self.abilities.mgetOrPut(Abilities.WORLDBUILDER, Ability()) = initAbility(false, AbilityOptions(3))
  self.abilities.mgetOrPut(Abilities.NOCLIP, Ability()) = initAbility(false, AbilityOptions(1))

proc addSaveData(self: Abilities, tag: CompoundTag) {.impl: "abilities_addSaveData".} =
  let saved = newCompoundTag()
  for name, ability in self.abilities.pairs:
    if (uint8(ability.options) and 1'u8) == 0:
      if ability.kind == AbilityType.Float:
        saved.putFloat(name, ability.value.floatVal)
      elif ability.kind == AbilityType.Bool:
        saved.putBoolean(name, ability.value.boolVal)
  self.permissions[].addSaveData(saved)
  tag.put(Abilities.tAG, saved)

proc loadSaveData(self: var Abilities, tag: CompoundTag) {.impl: "abilities_loadSaveData".} =
  if not tag.contains(Abilities.tAG, tagCompound):
    return
  let saved = tag.getCompound(Abilities.tAG)
  for name, ability in self.abilities.mpairs:
    if (uint8(ability.options) and 1'u8) != 0:
      continue
    if ability.kind == AbilityType.Float:
      if saved.contains(name, tagFloat):
        ability.value.floatVal = saved.getFloat(name)
    elif ability.kind == AbilityType.Bool:
      ability.value.boolVal = saved.getBoolean(name)
  self.permissions[].loadSaveData(saved)

proc isFlying(self: Abilities): bool {.impl: "abilities_isFlying".} =
  self.getBool(Abilities.FLYING) or self.getBool(Abilities.NOCLIP)

proc getBool(self: Abilities, name: string): bool {.impl: "abilities_getBool".} =
  self.abilities.getOrDefault(name).value.boolVal

proc getCommandPermissions(self: Abilities): CommandPermissionLevel {.impl: "abilities_getCommandPermissions".} =
  self.permissions[].getCommandPermissions()

proc setCommandPermissions(self: var Abilities, level: CommandPermissionLevel) {.impl: "abilities_setCommandPermissions".} =
  self.permissions[].setCommandPermissions(level)

proc setAbility(self: var Abilities, name: string, value: bool) {.impl: "abilities_setAbility".} =
  let ability = self.abilities.getPtr(name)
  if ability != nil:
    ability.value.boolVal = value

proc getAbility(self: var Abilities, name: string): ptr Ability {.impl: "abilities_getAbility".} =
  self.abilities.getPtr(name)

proc setAbility(self: var Abilities, name: string, value: float32) {.impl: "abilities_setAbilityV2".} =
  let ability = self.abilities.getPtr(name)
  if ability != nil:
    ability.value.floatVal = value

proc getAbilities(self: Abilities): ptr HashMap[string, Ability] {.impl: "abilities_getAbilities".} =
  unsafeAddr self.abilities

proc getAbility(self: Abilities, name: string): ptr Ability {.impl: "abilities_getAbilityV2".} =
  let abilities = unsafeAddr self.abilities
  abilities[].getPtr(name)

proc getFloat(self: Abilities, name: string): float32 {.impl: "abilities_getFloat".} =
  self.abilities.getOrDefault(name).value.floatVal

proc registerAbility(self: var Abilities, name: string, ability: Ability) {.impl: "abilities_registerAbility".} =
  self.abilities.mgetOrPut(name, Ability()) = ability
