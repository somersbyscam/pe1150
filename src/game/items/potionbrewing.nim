import api

proc construct(self: var PotionBrewingIngredient, item: Item, data: int32) {.impl: "potionbrewing_construct".} =
  self.itemId = int32(item.id)
  self.data = data

proc equals(self: PotionBrewingIngredient, inst: ItemInstance): bool {.impl: "potionbrewing_equals".} =
  if not inst.valid or inst.item == nil or inst.isNull():
    return false
  if inst.getId() != self.itemId:
    return false
  if self.data != -1:
    return self.data == inst.getAuxValue()
  true

proc getItemId(self: PotionBrewingIngredient): int32 {.impl: "potionbrewing_getItemId".} = self.itemId

proc getData(self: PotionBrewingIngredient): int32 {.impl: "potionbrewing_getData".} = self.data

proc initPotionBrewing(T: typedesc[PotionBrewing]) {.impl: "potionbrewing_initPotionBrewing".} =
  PotionBrewing.addContainer(initPotionBrewingIngredient(Item.mPotion, -1))
  PotionBrewing.addContainer(initPotionBrewingIngredient(Item.mSplash_potion, -1))
  PotionBrewing.addContainer(initPotionBrewingIngredient(Item.mLingering_potion, -1))
  PotionBrewing.addContainerRecipe(Item.mPotion, initPotionBrewingIngredient(Item.mSulphur, -1), Item.mSplash_potion)
  PotionBrewing.addContainerRecipe(Item.mSplash_potion, initPotionBrewingIngredient(Item.mDragon_breath, -1), Item.mLingering_potion)
  PotionBrewing.addMix(Potion.Water, initPotionBrewingIngredient(Item.mSpeckled_melon, -1), Potion.Mundane)
  PotionBrewing.addMix(Potion.Water, initPotionBrewingIngredient(Item.mGhast_tear, -1), Potion.Mundane)
  PotionBrewing.addMix(Potion.Water, initPotionBrewingIngredient(Item.mRabbitFoot, -1), Potion.Mundane)
  PotionBrewing.addMix(Potion.Water, initPotionBrewingIngredient(Item.mBlazePowder, -1), Potion.Mundane)
  PotionBrewing.addMix(Potion.Water, initPotionBrewingIngredient(Item.mSpider_eye, -1), Potion.Mundane)
  PotionBrewing.addMix(Potion.Water, initPotionBrewingIngredient(Item.mSugar, -1), Potion.Mundane)
  PotionBrewing.addMix(Potion.Water, initPotionBrewingIngredient(Item.mMagma_cream, -1), Potion.Mundane)
  PotionBrewing.addMix(Potion.Water, initPotionBrewingIngredient(Item.mYellowDust, -1), Potion.Thick)
  PotionBrewing.addMix(Potion.Water, initPotionBrewingIngredient(Item.mRedStone, -1), Potion.LongMundane)
  PotionBrewing.addMix(Potion.Water, initPotionBrewingIngredient(Item.mNether_wart, -1), Potion.Awkward)
  PotionBrewing.addMix(Potion.Awkward, initPotionBrewingIngredient(Item.mGoldenCarrot, -1), Potion.Nightvision)
  PotionBrewing.addMix(Potion.Nightvision, initPotionBrewingIngredient(Item.mRedStone, -1), Potion.LongNightvision)
  PotionBrewing.addMix(Potion.Nightvision, initPotionBrewingIngredient(Item.mFermented_spider_eye, -1), Potion.Invisibility)
  PotionBrewing.addMix(Potion.LongNightvision, initPotionBrewingIngredient(Item.mFermented_spider_eye, -1), Potion.LongInvisibility)
  PotionBrewing.addMix(Potion.Invisibility, initPotionBrewingIngredient(Item.mRedStone, -1), Potion.LongInvisibility)
  PotionBrewing.addMix(Potion.Awkward, initPotionBrewingIngredient(Item.mMagma_cream, -1), Potion.FireResistance)
  PotionBrewing.addMix(Potion.FireResistance, initPotionBrewingIngredient(Item.mRedStone, -1), Potion.LongFireResistance)
  PotionBrewing.addMix(Potion.Awkward, initPotionBrewingIngredient(Item.mRabbitFoot, -1), Potion.Leaping)
  PotionBrewing.addMix(Potion.Leaping, initPotionBrewingIngredient(Item.mRedStone, -1), Potion.LongLeaping)
  PotionBrewing.addMix(Potion.Leaping, initPotionBrewingIngredient(Item.mYellowDust, -1), Potion.StrongLeaping)
  PotionBrewing.addMix(Potion.Leaping, initPotionBrewingIngredient(Item.mFermented_spider_eye, -1), Potion.Slowness)
  PotionBrewing.addMix(Potion.LongLeaping, initPotionBrewingIngredient(Item.mFermented_spider_eye, -1), Potion.LongSlowness)
  PotionBrewing.addMix(Potion.Slowness, initPotionBrewingIngredient(Item.mRedStone, -1), Potion.LongSlowness)
  PotionBrewing.addMix(Potion.Swiftness, initPotionBrewingIngredient(Item.mFermented_spider_eye, -1), Potion.Slowness)
  PotionBrewing.addMix(Potion.LongSwiftness, initPotionBrewingIngredient(Item.mFermented_spider_eye, -1), Potion.LongSlowness)
  PotionBrewing.addMix(Potion.Awkward, initPotionBrewingIngredient(Item.mSugar, -1), Potion.Swiftness)
  PotionBrewing.addMix(Potion.Swiftness, initPotionBrewingIngredient(Item.mRedStone, -1), Potion.LongSwiftness)
  PotionBrewing.addMix(Potion.Swiftness, initPotionBrewingIngredient(Item.mYellowDust, -1), Potion.StrongSwiftness)
  PotionBrewing.addMix(Potion.Awkward, initPotionBrewingIngredient(Item.mFish_raw_pufferfish, -1), Potion.WaterBreathing)
  PotionBrewing.addMix(Potion.WaterBreathing, initPotionBrewingIngredient(Item.mRedStone, -1), Potion.LongWaterBreathing)
  PotionBrewing.addMix(Potion.Awkward, initPotionBrewingIngredient(Item.mSpeckled_melon, -1), Potion.Healing)
  PotionBrewing.addMix(Potion.Healing, initPotionBrewingIngredient(Item.mYellowDust, -1), Potion.StrongHealing)
  PotionBrewing.addMix(Potion.Healing, initPotionBrewingIngredient(Item.mFermented_spider_eye, -1), Potion.Harming)
  PotionBrewing.addMix(Potion.StrongHealing, initPotionBrewingIngredient(Item.mFermented_spider_eye, -1), Potion.StrongHarming)
  PotionBrewing.addMix(Potion.Harming, initPotionBrewingIngredient(Item.mYellowDust, -1), Potion.StrongHarming)
  PotionBrewing.addMix(Potion.Poison, initPotionBrewingIngredient(Item.mFermented_spider_eye, -1), Potion.Harming)
  PotionBrewing.addMix(Potion.LongPoison, initPotionBrewingIngredient(Item.mFermented_spider_eye, -1), Potion.Harming)
  PotionBrewing.addMix(Potion.StrongPoison, initPotionBrewingIngredient(Item.mFermented_spider_eye, -1), Potion.StrongHarming)
  PotionBrewing.addMix(Potion.Awkward, initPotionBrewingIngredient(Item.mSpider_eye, -1), Potion.Poison)
  PotionBrewing.addMix(Potion.Poison, initPotionBrewingIngredient(Item.mRedStone, -1), Potion.LongPoison)
  PotionBrewing.addMix(Potion.Poison, initPotionBrewingIngredient(Item.mYellowDust, -1), Potion.StrongPoison)
  PotionBrewing.addMix(Potion.Awkward, initPotionBrewingIngredient(Item.mGhast_tear, -1), Potion.Regeneration)
  PotionBrewing.addMix(Potion.Regeneration, initPotionBrewingIngredient(Item.mRedStone, -1), Potion.LongRegeneration)
  PotionBrewing.addMix(Potion.Regeneration, initPotionBrewingIngredient(Item.mYellowDust, -1), Potion.StrongRegeneration)
  PotionBrewing.addMix(Potion.Awkward, initPotionBrewingIngredient(Item.mBlazePowder, -1), Potion.Strength)
  PotionBrewing.addMix(Potion.Strength, initPotionBrewingIngredient(Item.mRedStone, -1), Potion.LongStrength)
  PotionBrewing.addMix(Potion.Strength, initPotionBrewingIngredient(Item.mYellowDust, -1), Potion.StrongStrength)
  PotionBrewing.addMix(Potion.Water, initPotionBrewingIngredient(Item.mFermented_spider_eye, -1), Potion.Weakness)
  PotionBrewing.addMix(Potion.Weakness, initPotionBrewingIngredient(Item.mRedStone, -1), Potion.LongWeakness)
  PotionBrewing.addMix(Potion.Awkward, initPotionBrewingIngredient(Item.mFermented_spider_eye, -1), Potion.Weakness)
  PotionBrewing.addMix(Potion.Mundane, initPotionBrewingIngredient(Item.mFermented_spider_eye, -1), Potion.Weakness)
  PotionBrewing.addMix(Potion.Thick, initPotionBrewingIngredient(Item.mFermented_spider_eye, -1), Potion.Weakness)
  PotionBrewing.addMix(Potion.Strength, initPotionBrewingIngredient(Item.mFermented_spider_eye, -1), Potion.Weakness)
  PotionBrewing.addMix(Potion.StrongStrength, initPotionBrewingIngredient(Item.mFermented_spider_eye, -1), Potion.Weakness)
  PotionBrewing.addMix(Potion.LongStrength, initPotionBrewingIngredient(Item.mFermented_spider_eye, -1), Potion.LongWeakness)
  PotionBrewing.addMix(Potion.LongMundane, initPotionBrewingIngredient(Item.mFermented_spider_eye, -1), Potion.LongWeakness)

proc addContainer(T: typedesc[PotionBrewing], ingredient: PotionBrewingIngredient) {.impl: "potionbrewing_addContainer".} =
  PotionBrewing.mValidContainers.add(ingredient)

proc addContainerRecipe(T: typedesc[PotionBrewing], input: Item, ingredient: PotionBrewingIngredient, output: Item) {.impl: "potionbrewing_addContainerRecipe".} =
  PotionBrewing.mContainerMixes.add(PotionBrewingContainerMix(source: input, ingredient: ingredient, output: output))

proc addMix(T: typedesc[PotionBrewing], input: ref Potion, ingredient: PotionBrewingIngredient, output: ref Potion) {.impl: "potionbrewing_addMix".} =
  PotionBrewing.mPotionMixes.add(PotionBrewingPotionMix(source: input, ingredient: ingredient, output: output))
  discard PotionBrewing.mValidIngredients.incl(ingredient.itemId)

proc isIngredient(T: typedesc[PotionBrewing], inst: ItemInstance): bool {.impl: "potionbrewing_isIngredient".} =
  for m in PotionBrewing.mContainerMixes:
    if m.ingredient.equals(inst):
      return true
  if inst.item == Item.mFish_raw_pufferfish:
    return true
  PotionBrewing.mValidIngredients.contains(inst.getId())

proc isContainerIngredient(T: typedesc[PotionBrewing], inst: ItemInstance): bool {.impl: "potionbrewing_isContainerIngredient".} =
  for m in PotionBrewing.mContainerMixes:
    if m.ingredient.equals(inst):
      return true
  false

proc isPotionIngredient(T: typedesc[PotionBrewing], inst: ItemInstance): bool {.impl: "potionbrewing_isPotionIngredient".} =
  if inst.item == Item.mFish_raw_pufferfish:
    return true
  PotionBrewing.mValidIngredients.contains(inst.getId())

proc hasMix(T: typedesc[PotionBrewing], input: ItemInstance, ingredient: ItemInstance): bool {.impl: "potionbrewing_hasMix".} =
  for m in PotionBrewing.mContainerMixes:
    if m.source.id == input.item.id and m.ingredient.equals(ingredient):
      return true
  PotionBrewing.hasPotionMix(input, ingredient)

proc hasContainerMix(T: typedesc[PotionBrewing], input: ItemInstance, ingredient: ItemInstance): bool {.impl: "potionbrewing_hasContainerMix".} =
  for m in PotionBrewing.mContainerMixes:
    if m.source.id == input.item.id and m.ingredient.equals(ingredient):
      return true
  false

proc hasPotionMix(T: typedesc[PotionBrewing], input: ItemInstance, ingredient: ItemInstance): bool {.impl: "potionbrewing_hasPotionMix".} =
  let potion = Potion.getPotion(input.getAuxValue())
  for m in PotionBrewing.mPotionMixes:
    if m.source == potion and m.ingredient.equals(ingredient):
      return true
  false

proc mix(T: typedesc[PotionBrewing], first: ItemInstance, second: ItemInstance): ItemInstance {.impl: "potionbrewing_mix".} =
  if second.valid and second.item != nil and not second.isNull():
    let potion = Potion.getPotion(second.getAuxValue())
    let item = second.item
    for m in PotionBrewing.mContainerMixes:
      if m.source.id == item.id and m.ingredient.equals(first):
        return initItemInstance(m.output, 1, second.getAuxValue())
    for m in PotionBrewing.mPotionMixes:
      if m.source == potion and m.ingredient.equals(first):
        return initItemInstance(item, 1, m.output[].getPotionId())
  initItemInstance(second)
