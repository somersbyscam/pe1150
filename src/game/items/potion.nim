import std/strutils
import api, itemutil

proc addPotion(T: typedesc[Potion], potion: ref Potion) {.impl: "potion_addPotion".} =
  let id = Potion.mLastId
  Potion.mLastId = id + 1
  potion.id = id
  Potion.mPotions[id] = potion

proc getPotionCount(T: typedesc[Potion]): int32 {.impl: "potion_getPotionCount".} =
  Potion.mLastId

proc construct(self: var Potion) {.impl: "potion_construct".} =
  self.id = 0
  self.prefix = ""
  self.descriptionId = ""
  self.effect = initMobEffectInstance(0)

proc construct(self: var Potion, prefix: string) {.impl: "potion_constructV2".} =
  self.id = 0
  self.prefix = prefix
  self.descriptionId = ""
  self.effect = initMobEffectInstance(0)

proc construct(self: var Potion, prefix: string, descriptionId: string, effect: MobEffectInstance) {.impl: "potion_constructV3".} =
  self.id = 0
  self.prefix = prefix
  self.descriptionId = descriptionId
  self.effect = effect

proc construct(self: var Potion, descriptionId: string, effect: MobEffectInstance) {.impl: "potion_constructV4".} =
  self.id = 0
  self.prefix = ""
  self.descriptionId = descriptionId
  self.effect = effect

proc initPotions(T: typedesc[Potion]) {.impl: "potion_initPotions".} =
  Potion.addPotion(Potion.Water)
  Potion.addPotion(Potion.Mundane)
  Potion.addPotion(Potion.LongMundane)
  Potion.addPotion(Potion.Thick)
  Potion.addPotion(Potion.Awkward)
  Potion.addPotion(Potion.Nightvision)
  Potion.addPotion(Potion.LongNightvision)
  Potion.addPotion(Potion.Invisibility)
  Potion.addPotion(Potion.LongInvisibility)
  Potion.addPotion(Potion.Leaping)
  Potion.addPotion(Potion.LongLeaping)
  Potion.addPotion(Potion.StrongLeaping)
  Potion.addPotion(Potion.FireResistance)
  Potion.addPotion(Potion.LongFireResistance)
  Potion.addPotion(Potion.Swiftness)
  Potion.addPotion(Potion.LongSwiftness)
  Potion.addPotion(Potion.StrongSwiftness)
  Potion.addPotion(Potion.Slowness)
  Potion.addPotion(Potion.LongSlowness)
  Potion.addPotion(Potion.WaterBreathing)
  Potion.addPotion(Potion.LongWaterBreathing)
  Potion.addPotion(Potion.Healing)
  Potion.addPotion(Potion.StrongHealing)
  Potion.addPotion(Potion.Harming)
  Potion.addPotion(Potion.StrongHarming)
  Potion.addPotion(Potion.Poison)
  Potion.addPotion(Potion.LongPoison)
  Potion.addPotion(Potion.StrongPoison)
  Potion.addPotion(Potion.Regeneration)
  Potion.addPotion(Potion.LongRegeneration)
  Potion.addPotion(Potion.StrongRegeneration)
  Potion.addPotion(Potion.Strength)
  Potion.addPotion(Potion.LongStrength)
  Potion.addPotion(Potion.StrongStrength)
  Potion.addPotion(Potion.Weakness)
  Potion.addPotion(Potion.LongWeakness)
  Potion.addPotion(Potion.Wither)

proc getPotionId(self: Potion): int32 {.impl: "potion_getPotionId".} = self.id

proc getName(self: Potion, potionType: PotionPotionType): string {.impl: "potion_getName".} =
  if self.descriptionId.len == 0:
    if self.prefix.len == 0:
      result = I18n.get("item.emptyPotion.name")
    else:
      result = I18n.get("potion.prefix." & self.prefix) & " " & I18n.get("item.potion.name")
  else:
    if self.prefix.len == 0:
      result = I18n.get("potion." & self.descriptionId & ".postfix")
    else:
      result = I18n.get("potion.prefix." & self.prefix) & " " & I18n.get("potion." & self.descriptionId & ".postfix")
  if int32(potionType) == 2:
    result = I18n.get("potion.prefix.linger") & " " & result
  elif int32(potionType) == 1:
    result = I18n.get("potion.prefix.grenade") & " " & result

proc getDescriptionId(self: Potion): string {.impl: "potion_getDescriptionId".} = self.descriptionId

proc getPrefix(self: Potion): string {.impl: "potion_getPrefix".} = self.prefix

proc appendFormattedPotionText(self: Potion, text: var string, potionType: PotionPotionType, durationScale: float32) {.impl: "potion_appendFormattedPotionText".} =
  if self.descriptionId == "":
    return
  let effect = MobEffect.mMobEffects[self.effect.getId()]
  let harmful = effect.isHarmful()
  var color = if harmful: formatRed else: formatGray
  text.add(Util.NEW_LINE & color & self.getPotentencyDescription(potionType, durationScale) & formatReset)
  if self.effect.getId() <= 0:
    return
  let modifiers = MobEffect.mMobEffects[self.effect.getId()].viewAttributeModifiers()
  if modifiers.len == 0:
    return
  color = formatDarkPurple
  text.add("\n\n" & color & I18n.get("potion.effects.whenDrank") & formatReset)

  let lineColor = if harmful: formatRed else: formatBlue
  for m in modifiers:
    let op = m.modifier.getOperation()
    var value = effect.getAttributeModifierValue(self.effect.getAmplifier(), m.modifier)
    if cast[uint32](op - 1) < 2:
      value = value * 100.0'f32
    let number = formatG6(float64(abs(value)))
    let name = I18n.get("attribute.name." & m.attribute[].getName())
    let key = (if value > 0.0'f32: "attribute.modifier.plus." else: "attribute.modifier.take.") & $op
    var line = I18n.get(key, @[number, name])
    let at = line.find(number) + number.len

    if at >= 0 and at <= line.len:
      line.insert("%", at)
    color = lineColor
    text.add(Util.NEW_LINE & color & line & formatReset)

proc getPotentencyDescription(self: Potion, potionType: PotionPotionType, durationScale: float32): string {.impl: "potion_getPotentencyDescription".} =
  result = Util.EMPTY_STRING
  if self.descriptionId.len == 0:
    result = I18n.get("potion.empty")
  else:
    result = I18n.get("potion." & self.descriptionId) & " "
    if self.effect.getDuration() < 2:
      result.add(self.effectPotencyToString())
    elif self.effect.getAmplifier() == 0:
      result.add(self.effectDurationToString(potionType, durationScale))
    else:
      let potency = self.effectPotencyToString() & " "
      result.add(potency & self.effectDurationToString(potionType, durationScale))

proc effectPotencyToString(self: Potion): string {.impl: "potion_effectPotencyToString".} =
  if self.effect.getAmplifier() >= 1:
    result = I18n.get("potion.potency." & $self.effect.getAmplifier())

proc effectDurationToString(self: Potion, potionType: PotionPotionType, durationScale: float32): string {.impl: "potion_effectDurationToString".} =
  var ticks: int32
  if int32(potionType) == 1:
    ticks = self.effect.getSplashDuration()
  elif int32(potionType) == 2:
    ticks = self.effect.getLingerDuration()
  else:
    ticks = ftoi(float32(self.effect.getDuration()) * durationScale)
  let seconds = (ticks div 0x14) mod 0x3c
  result = "(" & $(ticks div 0x4b0) & ":"

  let text = $seconds
  if text.len < 2:
    result.add('0')
  result.add(text)
  result.add(")")

proc getMobEffectId(self: Potion): int32 {.impl: "potion_getMobEffectId".} =
  self.effect.getId()

proc getMobEffect(self: Potion): ptr MobEffectInstance {.impl: "potion_getMobEffect".} =
  unsafeAddr self.effect

proc getPotion(T: typedesc[Potion], id: int32): ref Potion {.impl: "potion_getPotion".} =
  if cast[uint32](id) < 0x40:
    return Potion.mPotions[id]
  nil

proc getBasePotion(T: typedesc[Potion], potionType: int32): Item {.impl: "potion_getBasePotion".} =
  result = Item.mPotion
  if potionType == 2:
    result = Item.mLingering_potion
  if potionType == 1:
    result = Item.mSplash_potion
