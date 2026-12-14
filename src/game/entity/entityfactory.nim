import gamemath
import api
import "entitytypes"
import "entityutil"

const factoryRows = [
  (0x130a'i32, true), (0x130b'i32, true), (0x130c'i32, true), (0x130d'i32, true), (0x530e'i32, true),
  (0x30f'i32, true), (0x1310'i32, true), (0x2311'i32, true), (0x1312'i32, true), (0x8113'i32, true),
  (0x314'i32, true), (0x315'i32, true), (0x5316'i32, true), (0x205317'i32, true), (0x131d'i32, true),
  (0x131c'i32, true), (0x205318'i32, true), (0x205319'i32, true), (0x215b1a'i32, true), (0x215b1b'i32, true),
  (0x30b20'i32, true), (0xb21'i32, true), (0x110b22'i32, true), (0x40b23'i32, true), (0x10b24'i32, true),
  (0xb25'i32, true), (0xb26'i32, true), (0x40b27'i32, true), (0x40b28'i32, true), (0xb29'i32, true),
  (0xb2a'i32, true), (0xb2b'i32, true), (0x30b2c'i32, true), (0xb2d'i32, true), (0x110b2e'i32, true),
  (0x30b2f'i32, true), (0x110b30'i32, true), (0xb31'i32, true), (0xb32'i32, true), (0xb39'i32, true),
  (0x10b34'i32, true), (0xb35'i32, true), (0xb36'i32, true), (0x40b37'i32, true), (0x80054'i32, true),
  (0x80060'i32, true), (0x80061'i32, true), (0x80062'i32, true), (0x80064'i32, true), (0x40'i32, false),
  (0x41'i32, true), (0x42'i32, false), (0x400044'i32, true), (0x45'i32, true), (0x46'i32, false),
  (0x47'i32, true), (0x40004c'i32, false), (0x4d'i32, false), (0x40004f'i32, false), (0x400050'i32, true),
  (0x400051'i32, true), (0x400052'i32, true), (0x400053'i32, false), (0x400055'i32, false), (0x400056'i32, true),
  (0x400057'i32, false), (0x400058'i32, true), (0x400059'i32, false), (0x5b'i32, false), (0x5a'i32, true),
  (0x5d'i32, true), (0x40005e'i32, false), (0x400066'i32, false), (0x5f'i32, false), (0x400065'i32, false),
  (0x400067'i32, true), (0xb68'i32, true), (0xb69'i32, true)]

proc makeEntity(row: int32, group: EntityDefinitionGroup, id: EntityDefinitionIdentifier): Entity =
  template custom(e: untyped, renderer: int32): Entity =
    let x = e
    x.unkf4 = renderer
    Entity(x)
  case row
  of 0: newChicken(group, id)
  of 1: newCow(group, id)
  of 2: newPig(group, id)
  of 3: newSheep(group, id)
  of 4: newWolf(group, id)
  of 5: newVillager(group, id)
  of 6: newMushroomCow(group, id)
  of 7: newSquid(group, id)
  of 8: newRabbit(group, id)
  of 9: newBat(group, id)
  of 10: newIronGolem(group, id)
  of 11: newSnowGolem(group, id)
  of 12: newOcelot(group, id)
  of 13, 16, 17, 18, 19: newHorse(group, id)
  of 14: newLlama(group, id)
  of 15: newPolarBear(group, id)
  of 20: newZombie(group, id)
  of 21: newCreeper(group, id)
  of 22: newSkeleton(group, id)
  of 23: newSpider(group, id)
  of 24: custom(newPigZombie(group, id), 17)
  of 25: newSlime(group, id)
  of 26: newEnderMan(group, id)
  of 27: newSilverfish(group, id)
  of 28: newCaveSpider(group, id)
  of 29: newGhast(group, id)
  of 30: newLavaSlime(group, id)
  of 31: newBlaze(group, id)
  of 32: custom(newZombieVillager(group, id), 45)
  of 33: newWitch(group, id)
  of 34: custom(newSkeleton(group, id), 69)
  of 35: custom(newZombie(group, id), 68)
  of 36: custom(newSkeleton(group, id), 70)
  of 37: newGuardian(group, id)
  of 38:
    let g = newGuardian(group, id)
    g.setElder(true)
    g
  of 39: newVindicationIllager(group, id)
  of 40: newWitherBoss(group, id)
  of 41: newEnderDragon(group, id)
  of 42: newShulker(group, id)
  of 43: newEndermite(group, id)
  of 44: newMinecartRideable(group, id)
  of 45: newMinecartHopper(group, id)
  of 46: newMinecartTNT(group, id)
  of 47: newMinecartChest(group, id)
  of 48: newMinecartCommandBlock(group, id)
  of 49: newItemEntity(group, id)
  of 50: newPrimedTnt(group, id)
  of 51: newFallingBlock(group, id)
  of 52: newExperiencePotion(group, id)
  of 53: newExperienceOrb(group, id)
  of 54: newEyeOfEnder(group, id)
  of 55: newEnderCrystal(group, id)
  of 56: newShulkerBullet(group, id)
  of 57: newFishingHook(group, id)
  of 58: newDragonFireball(group, id)
  of 59: newArrow(group, id)
  of 60: newSnowball(group, id)
  of 61: newThrownEgg(group, id)
  of 62: newPainting(group, id)
  of 63: newLargeFireball(group, id)
  of 64, 74: newThrownPotion(group, id)
  of 65: newThrownEnderpearl(group, id)
  of 66: newLeashFenceKnotEntity(group, id)
  of 67, 68: newWitherSkull(group, id)
  of 69: newBoat(group, id)
  of 70: newLightningBolt(group, id)
  of 71: newSmallFireball(group, id)
  of 72: newLlamaSpit(group, id)
  of 73: newAreaEffectCloud(group, id)
  of 75: newEvocationFang(group, id)
  of 76: newEvocationIllager(group, id)
  of 77: newVex(group, id)
  else: nil
proc setDefinitionGroup(T: typedesc[EntityFactory], group: EntityDefinitionGroup) {.impl: "entityfactory_setDefinitionGroup".} =
  if EntityFactory.mDefinitions == nil:
    EntityFactory.mDefinitions = group
    EntityFactory.mFactories.clear()
    for i, row in factoryRows:
      EntityFactory.mFactories[GlobalScope.entityTypeToString(EntityType(row[0]), EntityTypeNamespaceRules(0))] = int32(i)
  inc EntityFactory.mRefCount

proc clearDefinitionGroup(T: typedesc[EntityFactory]) {.impl: "entityfactory_clearDefinitionGroup".} =
  dec EntityFactory.mRefCount
  if EntityFactory.mRefCount == 0:
    EntityFactory.mDefinitions = nil

proc readConstructionData(tag: CompoundTag, id: var EntityDefinitionIdentifier, pos: var Vec3, rot: var Vec2): bool =
  id.identifier = ""
  let definitions = tag.getList("definitions")
  if definitions != nil and 0 < definitions.size():
    let first = definitions.get(0)
    if int32(first.getId()) == 8 and StringTag(first).data.len != 0:
      id = initEntityDefinitionIdentifier(StringTag(first).data.substr(1))
  if tag.contains("id"):
    let legacy = tag.getInt("id")
    if id.identifier.len == 0:
      id = initEntityDefinitionIdentifier(EntityType(legacy))
  if id.identifier.len == 0:
    return false
  id.identifier = GlobalScope.entityTypeResolveAlias(id.identifier, EntityTypeNamespaceRules(0))
  let posList = tag.getList("Pos")
  let rotList = tag.getList("Rotation")
  pos.x = posList.getFloat(0)
  let y = posList.getFloat(1)
  let low = maxss(y, -5.0'f32)
  pos.y = if 266.0'f32 < y: 266.0'f32 else: low
  pos.z = posList.getFloat(2)
  if rotList != nil:
    rot.y = float32(float64(rotList.getFloat(0)) mod 360.0)
    rot.x = float32(float64(rotList.getFloat(1)) mod 360.0)
  true

proc createFromFactory(identifier: EntityDefinitionIdentifier, pos: Vec3, rot: Vec2): Entity =
  if EntityFactory.mDefinitions == nil or identifier.namespace != "minecraft":
    return nil
  let node = EntityFactory.mFactories.findNode(identifier.identifier)
  if node == 0:
    return nil
  let entity = makeEntity(EntityFactory.mFactories.nodeVal(node), EntityFactory.mDefinitions, identifier)
  if entity == nil:
    return nil
  entity.setPos(pos)
  entity.unk9c = pos
  entity.setRot(rot)
  entity.chunkPos = initChunkPos(pos)
  entity.setPreviousPosRot(pos, rot)
  if identifier.initEvent.len != 0:
    entity.updateDescription()
    var params: VariantParameterList
    entity.description[].executeEvent(entity, identifier.initEvent, params)
  entity.updateDescription()
  entity.moveTo(pos, rot)
  entity

proc loadEntity(T: typedesc[EntityFactory], tag: CompoundTag): Entity {.impl: "entityfactory_loadEntity".} =
  if tag == nil:
    return nil
  var pos: Vec3
  var rot: Vec2
  var id = initEntityDefinitionIdentifier()
  id.namespace = "minecraft"
  if not readConstructionData(tag, id, pos, rot):
    return nil
  if id == initEntityDefinitionIdentifier(EntityType(0x110b2e)):
    if tag.contains(Npc.SKIN_ID_TAG):
      id = initEntityDefinitionIdentifier(EntityType(0x133))
  discard id.getCanonicalName()
  let entity = createFromFactory(id, pos, rot)
  if entity == nil:
    return nil
  entity.initMethod = EntityInitializationMethod(1)
  discard entity.load(tag)
  if entity.isRemoved():
    return nil
  entity

proc fixLegacyEntity(T: typedesc[EntityFactory], region: BlockSource, tag: CompoundTag): Entity {.impl: "entityfactory_fixLegacyEntity".} =
  if tag != nil:
    var pos: Vec3
    var rot: Vec2
    var id = initEntityDefinitionIdentifier()
    id.namespace = "minecraft"
    if readConstructionData(tag, id, pos, rot):
      discard id.getCanonicalName()
      if id == initEntityDefinitionIdentifier(EntityType(0x4e)):
        discard ChalkboardBlockEntity.convertFromEntity(region, tag)
  nil

proc createEntity(T: typedesc[EntityFactory], kind: string, identifier: EntityDefinitionIdentifier, summoner: Entity, pos: Vec3, rot: Vec2): Entity {.impl: "entityfactory_createEntity".} =
  if kind != "spawned":
    if kind != "summoned":
      if kind == "born":
        return EntityFactory.createBornEntity(identifier, summoner)
      if kind == "transformed":
        return EntityFactory.createTransformedEntity(identifier, summoner)
      return nil
    return EntityFactory.createSpawnedEntity(identifier, summoner, pos, Vec2())
  EntityFactory.createSpawnedEntity(identifier, summoner, pos, rot)

proc createSpawnedEntity(T: typedesc[EntityFactory], identifier: EntityDefinitionIdentifier, summoner: Entity, pos: Vec3, rot: Vec2): Entity {.impl: "entityfactory_createSpawnedEntity".} =
  result = createFromFactory(identifier, pos, rot)
  if result != nil and result.description != nil:
    result.initParams.paramSetEntity("self", result)
    if summoner != nil:
      result.initParams.paramSetEntity("other", summoner)
    result.initMethod = EntityInitializationMethod(2)

proc createSummonedEntity(T: typedesc[EntityFactory], identifier: EntityDefinitionIdentifier, summoner: Entity, pos: Vec3): Entity {.impl: "entityfactory_createSummonedEntity".} =
  EntityFactory.createSpawnedEntity(identifier, summoner, pos, Vec2())

proc createBornEntity(T: typedesc[EntityFactory], identifier: EntityDefinitionIdentifier, parent: Entity): Entity {.impl: "entityfactory_createBornEntity".} =
  result = createFromFactory(identifier, parent.pos, Vec2(x: 0, y: parent.rot.y))
  if result != nil and result.description != nil:
    result.initParams.paramSetEntity("other", parent)
    result.initMethod = EntityInitializationMethod(3)

proc createTransformedEntity(T: typedesc[EntityFactory], identifier: EntityDefinitionIdentifier, source: Entity): Entity {.impl: "entityfactory_createTransformedEntity".} =
  result = createFromFactory(identifier, source.pos, source.rot)
  if result != nil and result.description != nil:
    result.initParams.paramSetEntity("other", source)
    result.initMethod = EntityInitializationMethod(4)
    result.setNameTag(source.getNameTag())
    result.setNameTagVisible(source.getNameTag().len != 0)
    result.velocity = source.velocity
    source.remove()

proc buildEntityTypeEnum(T: typedesc[EntityFactory]): seq[string] {.impl: "entityfactory_buildEntityTypeEnum".} =
  var names: SortedSet[string]
  for row in factoryRows:
    if row[1]:
      names.incl GlobalScope.entityTypeToString(EntityType(row[0]), EntityTypeNamespaceRules(0))
  for n in names:
    result.add n

proc lookupEntityType(T: typedesc[EntityFactory], identifier: EntityDefinitionIdentifier): EntityType {.impl: "entityfactory_lookupEntityType".} =
  for row in factoryRows:
    if identifier.identifier == GlobalScope.entityTypeToString(EntityType(row[0]), EntityTypeNamespaceRules(0)):
      return EntityType(row[0])
  EntityType(1)
