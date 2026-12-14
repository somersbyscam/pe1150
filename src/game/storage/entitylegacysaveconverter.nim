import api
import game/entity/entitytypes

proc convertSave(T: typedesc[EntityLegacySaveConverter], entity: Entity, tag: CompoundTag) {.impl: "entitylegacysaveconverter_convertSave".} =
  EntityLegacySaveConverter.genericConvert(entity, tag)
  case entity.getEntityTypeId()
  of 0x5a: EntityLegacySaveConverter.convertBoat(entity, tag)
  of 0x5316: EntityLegacySaveConverter.convertOcelot(entity, tag)
  of 0x30f: EntityLegacySaveConverter.convertVillager(entity, tag)
  of 0x1312: EntityLegacySaveConverter.convertRabbit(entity, tag)
  of 0x110b22: EntityLegacySaveConverter.convertSkeleton(entity, tag)
  of 0x30b20, 0x10b24: EntityLegacySaveConverter.convertZombie(entity, tag)
  of 0x530e: EntityLegacySaveConverter.convertWolf(entity, tag)
  of 0x205317, 0x215b1a, 0x215b1b, 0x205319, 0x205318: EntityLegacySaveConverter.convertHorse(entity, tag)
  of 0x2311: EntityLegacySaveConverter.convertSquid(entity, tag)
  of 0x40b23, 0x40b28: EntityLegacySaveConverter.convertSpider(entity, tag)
  of 0xb25, 0xb2a: EntityLegacySaveConverter.convertSlime(entity, tag)
  of 0x40b27: EntityLegacySaveConverter.convertSilverfish(entity, tag)
  of 0x130d: EntityLegacySaveConverter.convertSheep(entity, tag)
  of 0x130c: EntityLegacySaveConverter.convertPig(entity, tag)
  of 0x315: EntityLegacySaveConverter.convertSnowgolem(entity, tag)
  of 0x130b, 0x1310: EntityLegacySaveConverter.convertCow(entity, tag)
  of 0x80054: EntityLegacySaveConverter.convertMinecart(entity, tag)
  of 0x80060: EntityLegacySaveConverter.convertMinecartHopper(entity, tag)
  of 0x80061: EntityLegacySaveConverter.convertMinecartTNT(entity, tag)
  of 0xb26: EntityLegacySaveConverter.convertEnderman(entity, tag)
  of 0xb21: EntityLegacySaveConverter.convertCreeper(entity, tag)
  of 0x130a: EntityLegacySaveConverter.convertChicken(entity, tag)
  of 0x314: EntityLegacySaveConverter.convertIronGolem(entity, tag)
  of 0x30b2c: EntityLegacySaveConverter.convertZombieVillager(entity, tag)
  else: return
  entity.initMethod = EntityInitializationMethod(6)

proc convertBoat(T: typedesc[EntityLegacySaveConverter], entity: Entity, tag: CompoundTag) {.impl: "entitylegacysaveconverter_convertBoat".} =
  if tag.contains("woodID"):
    entity.setVariant(int32(tag.getByte("woodID")))

proc convertOcelot(T: typedesc[EntityLegacySaveConverter], entity: Entity, tag: CompoundTag) {.impl: "entitylegacysaveconverter_convertOcelot".} =
  let cat = tag.getByte("CatType")
  if tag.getInt("Age") < 0:
    entity.addDefinitionGroup("minecraft:ocelot_baby")
  else:
    entity.addDefinitionGroup("minecraft:ocelot_adult")
  if entity.getOwnerId().id == -1:
    entity.addDefinitionGroup("minecraft:ocelot_wild")
  else:
    entity.addDefinitionGroup("minecraft:ocelot_tame")
  if cat == 3:
    entity.addDefinitionGroup("minecraft:ocelot_siamese")
  elif cat == 2:
    entity.addDefinitionGroup("minecraft:ocelot_tabby")
  elif cat == 1:
    entity.addDefinitionGroup("minecraft:ocelot_tuxedo")

proc addCareer(entity: Entity, career: string, behavior: string) =
  entity.addDefinitionGroup(career)
  entity.addDefinitionGroup(behavior)

proc convertVillager(T: typedesc[EntityLegacySaveConverter], entity: Entity, tag: CompoundTag) {.impl: "entitylegacysaveconverter_convertVillager".} =
  if tag.getInt("Age") < 0:
    entity.addDefinitionGroup("baby")
  else:
    entity.addDefinitionGroup("adult")
  let profession = tag.getInt("Profession")
  let career = tag.getInt("Career")
  case profession
  of 0:
    addCareer(entity, (case career
      of 2: "fisherman"
      of 3: "shepherd"
      of 4: "fletcher"
      else: "farmer"), "behavior_peasant")
  of 1:
    addCareer(entity, "librarian", "behavior_non_peasant")
  of 2:
    addCareer(entity, "cleric", "behavior_non_peasant")
  of 3:
    addCareer(entity, (case career
      of 2: "weaponsmith"
      of 3: "toolsmith"
      else: "armorer"), "behavior_non_peasant")
  of 4:
    addCareer(entity, (if career == 2: "leatherworker" else: "butcher"), "behavior_non_peasant")
  else:
    discard

proc convertRabbit(T: typedesc[EntityLegacySaveConverter], entity: Entity, tag: CompoundTag) {.impl: "entitylegacysaveconverter_convertRabbit".} =
  let rabbit = tag.getInt("RabbitType")
  entity.setVariant(rabbit)
  if tag.getInt("Age") < 0:
    entity.addDefinitionGroup("baby")
  else:
    entity.addDefinitionGroup("adult")
  case rabbit
  of 0: entity.addDefinitionGroup("coat_brown")
  of 1: entity.addDefinitionGroup("coat_white")
  of 2: entity.addDefinitionGroup("coat_black")
  of 3: entity.addDefinitionGroup("coat_splotched")
  of 4: entity.addDefinitionGroup("coat_desert")
  of 5: entity.addDefinitionGroup("coat_salt")
  else: discard

proc useDefinition(entity: Entity, entityType: int32) =
  entity.setBaseDefinition(GlobalScope.entityTypeToString(EntityType(entityType), EntityTypeNamespaceRules(1)), true, false)

proc convertSkeleton(T: typedesc[EntityLegacySaveConverter], entity: Entity, tag: CompoundTag) {.impl: "entitylegacysaveconverter_convertSkeleton".} =
  let kind = int32(tag.getByte("SkeletonType"))
  entity.setVariant(kind)
  case kind
  of 0: useDefinition(entity, 0x110b22)
  of 1: useDefinition(entity, 0x110b30)
  of 2: useDefinition(entity, 0x110b2e)
  else: discard

proc convertZombie(T: typedesc[EntityLegacySaveConverter], entity: Entity, tag: CompoundTag) {.impl: "entitylegacysaveconverter_convertZombie".} =
  let kind = int32(tag.getByte("ZombieType"))
  entity.setVariant(kind)
  let baby = tag.getBoolean("IsBaby")
  let jockey = tag.getBoolean("WantsToBeJockey")
  case kind
  of 0:
    useDefinition(entity, 0x30b20)
    entity.addDefinitionGroup(if baby: "minecraft:zombie_baby" else: "minecraft:zombie_adult")
    if jockey:
      entity.addDefinitionGroup("minecraft:zombie_jockey")
  of 1:
    useDefinition(entity, 0x30b2c)
    entity.addDefinitionGroup(if baby: "baby" else: "adult")
    if jockey:
      entity.addDefinitionGroup("jockey")
    case tag.getInt("Profession")
    of 0: entity.addDefinitionGroup("farmer")
    of 1: entity.addDefinitionGroup("librarian")
    of 2: entity.addDefinitionGroup("cleric")
    of 3: entity.addDefinitionGroup("weaponsmith")
    of 4: entity.addDefinitionGroup("butcher")
    else: discard
  of 2:
    useDefinition(entity, 0x30b2f)
    entity.addDefinitionGroup(if baby: "minecraft:zombie_husk_baby" else: "minecraft:zombie_husk_adult")
    if jockey:
      entity.addDefinitionGroup("minecraft:zombie_husk_jockey")
  of 3:
    useDefinition(entity, 0x10b24)
    entity.addDefinitionGroup(if baby: "minecraft:pig_zombie_baby" else: "minecraft:pig_zombie_adult")
  else:
    discard

proc convertWolf(T: typedesc[EntityLegacySaveConverter], entity: Entity, tag: CompoundTag) {.impl: "entitylegacysaveconverter_convertWolf".} =
  if tag.getInt("Age") < 0:
    entity.addDefinitionGroup("minecraft:wolf_baby")
  else:
    entity.addDefinitionGroup("minecraft:wolf_adult")
  if entity.getOwnerId().id == -1:
    entity.addDefinitionGroup("minecraft:wolf_wild")
  else:
    entity.addDefinitionGroup("minecraft:wolf_tame")
  if tag.contains("CollarColor"):
    entity.setColor(Palette.fromByte(tag.getByte("CollarColor")))
  if tag.getBoolean("Angry"):
    entity.addDefinitionGroup("minecraft:wolf_angry")

proc addTameness(entity: Entity, age: int32, prefix: string) =
  if entity.getOwnerId().id == -1:
    if age >= 0:
      entity.addDefinitionGroup(prefix & "_wild")
  else:
    entity.addDefinitionGroup(prefix & "_tamed")

proc isUsable(item: ItemInstance): bool =
  item.valid and item.item != nil and not item.isNull()

proc convertHorse(T: typedesc[EntityLegacySaveConverter], entity: Entity, tag: CompoundTag) {.impl: "entitylegacysaveconverter_convertHorse".} =
  let age = tag.getInt("Age")
  let kind = tag.getInt("Type")
  let variant = tag.getInt("Variant")
  let chested = tag.getBoolean("ChestedHorse")
  let health = tag.getFloat("CurrentHealth")
  let maxHealth = tag.getFloat("MaxHealth")
  entity.setSaddle(tag.getBoolean("Saddled"))

  Mob(entity).getMutableAttribute(SharedAttributes.HEALTH).setRange(0'f32, health, maxHealth)
  entity.setMarkVariant((variant shr 8) and 0xff)
  Horse(entity).setType(kind)
  case kind
  of 1:
    useDefinition(entity, 0x205318)
    entity.addDefinitionGroup(if age < 0: "minecraft:donkey_baby" else: "minecraft:donkey_adult")
    addTameness(entity, age, "minecraft:donkey")
    entity.addDefinitionGroup(if chested: "minecraft:donkey_chested" else: "minecraft:donkey_unchested")
  of 2:
    useDefinition(entity, 0x205319)
    entity.addDefinitionGroup(if age < 0: "minecraft:mule_baby" else: "minecraft:mule_adult")
    addTameness(entity, age, "minecraft:mule")
    entity.addDefinitionGroup(if chested: "minecraft:mule_chested" else: "minecraft:mule_unchested")
  of 3:
    useDefinition(entity, 0x215b1b)
  of 4:
    useDefinition(entity, 0x215b1a)
    entity.addDefinitionGroup("minecraft:skeleton_horse_adult")
  else:
    useDefinition(entity, 0x205317)
    entity.addDefinitionGroup(if age < 0: "minecraft:horse_baby" else: "minecraft:horse_adult")
    addTameness(entity, age, "minecraft:horse")
  let saddleSlots = if kind == 0: 2'i32 else: 1'i32
  let chestSlots = if cast[uint32](kind -% 1) < 2'u32: Horse.DONKEY_CHEST_COUNT else: 0'i32
  entity.containerComponent = newContainerComponent(entity)
  let total = chestSlots +% saddleSlots
  entity.containerComponent.rebuildContainer(ContainerType(0xc), total, 0, false, 0)
  if chested and tag.contains("ChestItems"):
    let list = tag.getList("ChestItems")
    var i = 0'i32
    while i < list.size():
      let itemTag = list.getCompound(uint32(i))
      let slot = int32(itemTag.getByte("Slot"))
      if saddleSlots < slot and slot < chestSlots:
        entity.containerComponent.container.setItem(slot, ItemInstance.fromTag(itemTag))
      inc i
  if 0 < total and tag.contains("SaddleItem"):
    let item = ItemInstance.fromTag(tag.getCompound("SaddleItem"))
    if isUsable(item) and item.getId() == int32(Item.mSaddle.id):
      entity.containerComponent.container.setItem(0, item)
  if 1 < total and tag.contains("ArmorItem"):
    let item = ItemInstance.fromTag(tag.getCompound("ArmorItem"))
    if isUsable(item):
      let id = item.getId()
      if id == int32(Item.mIronHorseArmor.id) or id == int32(Item.mGoldHorseArmor.id) or
          id == int32(Item.mDiamondHorseArmor.id) or id == int32(Item.mLeatherHorseArmor.id):
        entity.containerComponent.container.setItem(1, item)
  if entity.hasSaddle():
    entity.addDefinitionGroup("minecraft:horse_saddled")
  Mob(entity).updateEquipment()

proc convertSquid(T: typedesc[EntityLegacySaveConverter], entity: Entity, tag: CompoundTag) {.impl: "entitylegacysaveconverter_convertSquid".} =
  if tag.getInt("Age") < 0:
    entity.addDefinitionGroup("minecraft:squid_baby")

proc convertSpider(T: typedesc[EntityLegacySaveConverter], entity: Entity, tag: CompoundTag) {.impl: "entitylegacysaveconverter_convertSpider".} =
  if not tag.contains("LinksTag"):
    entity.addDefinitionGroup("minecraft:spider_neutral")
  else:
    entity.addDefinitionGroup("minecraft:spider_jockey")

proc convertSlime(T: typedesc[EntityLegacySaveConverter], entity: Entity, tag: CompoundTag) {.impl: "entitylegacysaveconverter_convertSlime".} =
  let size = tag.getByte("Size")
  if size == 2:
    entity.addDefinitionGroup("minecraft:slime_medium")
  elif size == 4:
    entity.addDefinitionGroup("minecraft:slime_large")
  else:
    entity.addDefinitionGroup("minecraft:slime_small")

proc convertSilverfish(T: typedesc[EntityLegacySaveConverter], entity: Entity, tag: CompoundTag) {.impl: "entitylegacysaveconverter_convertSilverfish".} =
  entity.addDefinitionGroup("minecraft:silverfish_calm")

proc convertSheep(T: typedesc[EntityLegacySaveConverter], entity: Entity, tag: CompoundTag) {.impl: "entitylegacysaveconverter_convertSheep".} =
  if tag.getInt("Age") < 0:
    entity.addDefinitionGroup("minecraft:sheep_baby")
  else:
    entity.addDefinitionGroup("minecraft:sheep_adult")
  entity.addDefinitionGroup("minecraft:sheep_dyeable")
  if entity.getStatusFlag(EntityFlags(0x1d)):
    entity.addDefinitionGroup("minecraft:sheep_sheared")

proc convertPig(T: typedesc[EntityLegacySaveConverter], entity: Entity, tag: CompoundTag) {.impl: "entitylegacysaveconverter_convertPig".} =
  let age = tag.getInt("Age")
  if age < 0:
    entity.addDefinitionGroup("minecraft:pig_baby")
  else:
    entity.addDefinitionGroup("minecraft:pig_adult")
  if entity.hasSaddle():
    entity.addDefinitionGroup("minecraft:pig_saddled")
  elif age >= 0:
    entity.addDefinitionGroup("minecraft:pig_unsaddled")

proc convertSnowgolem(T: typedesc[EntityLegacySaveConverter], entity: Entity, tag: CompoundTag) {.impl: "entitylegacysaveconverter_convertSnowgolem".} =
  if tag.getBoolean("PumpkinID"):
    entity.addDefinitionGroup("minecraft:snowman_sheared")

proc convertCow(T: typedesc[EntityLegacySaveConverter], entity: Entity, tag: CompoundTag) {.impl: "entitylegacysaveconverter_convertCow".} =
  if tag.getInt("Age") < 0:
    entity.addDefinitionGroup("minecraft:cow_baby")
  else:
    entity.addDefinitionGroup("minecraft:cow_adult")

proc convertMinecart(T: typedesc[EntityLegacySaveConverter], entity: Entity, tag: CompoundTag) {.impl: "entitylegacysaveconverter_convertMinecart".} =
  entity.addDefinitionGroup("minecraft:cart_active")

proc convertMinecartHopper(T: typedesc[EntityLegacySaveConverter], entity: Entity, tag: CompoundTag) {.impl: "entitylegacysaveconverter_convertMinecartHopper".} =
  entity.addDefinitionGroup("minecraft:hopper_active")

proc convertMinecartTNT(T: typedesc[EntityLegacySaveConverter], entity: Entity, tag: CompoundTag) {.impl: "entitylegacysaveconverter_convertMinecartTNT".} =
  entity.addDefinitionGroup("minecraft:inactive")

proc convertEnderman(T: typedesc[EntityLegacySaveConverter], entity: Entity, tag: CompoundTag) {.impl: "entitylegacysaveconverter_convertEnderman".} =
  if entity.getTargetId().id == -1:
    entity.addDefinitionGroup("minecraft:enderman_calm")
  else:
    entity.addDefinitionGroup("minecraft:enderman_angry")

proc convertCreeper(T: typedesc[EntityLegacySaveConverter], entity: Entity, tag: CompoundTag) {.impl: "entitylegacysaveconverter_convertCreeper".} =
  if not tag.getBoolean("IsPowered"):
    entity.addDefinitionGroup("minecraft:hunting")
  else:
    entity.addDefinitionGroup("minecraft:charged_creeper")

proc convertChicken(T: typedesc[EntityLegacySaveConverter], entity: Entity, tag: CompoundTag) {.impl: "entitylegacysaveconverter_convertChicken".} =
  if tag.getInt("Age") < 0:
    entity.addDefinitionGroup("minecraft:chicken_baby")
  else:
    entity.addDefinitionGroup("minecraft:chicken_adult")

proc convertIronGolem(T: typedesc[EntityLegacySaveConverter], entity: Entity, tag: CompoundTag) {.impl: "entitylegacysaveconverter_convertIronGolem".} =
  if not tag.getBoolean("PlayerCreated"):
    entity.addDefinitionGroup("minecraft:village_created")
  else:
    entity.addDefinitionGroup("minecraft:player_created")

proc convertZombieVillager(T: typedesc[EntityLegacySaveConverter], entity: Entity, tag: CompoundTag) {.impl: "entitylegacysaveconverter_convertZombieVillager".} =
  if tag.getInt("Age") < 0:
    entity.addDefinitionGroup("baby")
  else:
    entity.addDefinitionGroup("adult")
  case tag.getInt("Profession")
  of 1: entity.addDefinitionGroup("librarian")
  of 2: entity.addDefinitionGroup("cleric")
  of 3: entity.addDefinitionGroup("weaponsmith")
  of 4: entity.addDefinitionGroup("butcher")
  else: entity.addDefinitionGroup("farmer")

proc genericConvert(T: typedesc[EntityLegacySaveConverter], entity: Entity, tag: CompoundTag) {.impl: "entitylegacysaveconverter_genericConvert".} =
  if tag.getInt64("LeasherID") != 0:
    let leashed = entity.description.identifier.id & "_leashed"
    if not entity.hasDefinitionGroup(leashed):
      entity.addDefinitionGroup(leashed)
