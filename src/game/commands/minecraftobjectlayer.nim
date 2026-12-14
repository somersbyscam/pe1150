import api
import game/commands/commandstypes
import game/components/componentstypes

proc convertArgToBlockPos(self: MinecraftObjectLayer, origin: CommandOrigin, bag: CommandPropertyBag, name: string): BlockPos {.impl: "minecraftobjectlayer_convertArgToBlockPos".} =
  self.convertArgToBlockPos(origin.getBlockPosition(), bag, name)

proc bagRotation(bag: CommandPropertyBag, name: string): RelativeRotation =
  let json = bag.bag.json
  if not json.isNull() and json.isObject():
    result = jsonToRelativeRotation(json[name])

proc convertArgToBlockPos(self: MinecraftObjectLayer, base: BlockPos, bag: CommandPropertyBag, name: string): BlockPos {.impl: "minecraftobjectlayer_convertArgToBlockPosV2".} =
  var pos = initRelativeBlockPos()
  let json = bag.bag.json
  if not json.isNull() and json.isObject():
    let value = json[name]
    if value.isObject() and value["x"].isNumeric() and value["y"].isNumeric() and value["z"].isNumeric():
      pos = jsonToRelativeBlockPos(value)
  pos.getBlockPos(base)

proc convertArgToBlockPos(self: MinecraftObjectLayer, entity: Entity, bag: CommandPropertyBag, name: string): BlockPos {.impl: "minecraftobjectlayer_convertArgToBlockPosV3".} =
  self.convertArgToBlockPos(initBlockPos(self.getFeetPos(entity)), bag, name)

proc getFeetPos(self: MinecraftObjectLayer, entity: Entity): Vec3 {.impl: "minecraftobjectlayer_getFeetPos".} =
  result = entity.getPos()
  if entity.isRiding() and not (entity.aabb.min.y >= entity.ride.aabb.min.y):
    result.y = entity.ride.aabb.min.y
  else:
    result.y = entity.aabb.min.y

proc convertArgToVec3(self: MinecraftObjectLayer, bag: CommandPropertyBag, name: string): Vec3 {.impl: "minecraftobjectlayer_convertArgToVec3".} =
  let json = bag.bag.json
  if not json.isNull() and json.isObject():
    let value = json[name]
    if value.isObject() and value["x"].isNumeric() and value["y"].isNumeric() and value["z"].isNumeric():
      result.x = value["x"].asFloat(0)
      result.y = value["y"].asFloat(0)
      result.z = value["z"].asFloat(0)

proc convertArgToRotation(self: MinecraftObjectLayer, base: Vec2, bag: CommandPropertyBag, yawName: string, pitchName: string): Vec2 {.impl: "minecraftobjectlayer_convertArgToRotation".} =
  result = base
  if bag.bag.has(yawName):
    let yaw = bagRotation(bag, yawName)
    result.x = if yaw.relative: yaw.rotation + base.x else: yaw.rotation
  if bag.bag.has(pitchName):
    let pitch = bagRotation(bag, pitchName)
    result.y = if pitch.relative: pitch.rotation + base.y else: pitch.rotation

proc convertArgToRotation(self: MinecraftObjectLayer, entity: Entity, bag: CommandPropertyBag, yawName: string, pitchName: string): Vec2 {.impl: "minecraftobjectlayer_convertArgToRotationV2".} =
  self.convertArgToRotation(entity.getRotation(), bag, yawName, pitchName)

proc convertArgToTarget(self: MinecraftObjectLayer, origin: CommandOrigin, bag: CommandPropertyBag, name: string): CommandTarget {.impl: "minecraftobjectlayer_convertArgToTarget".} =
  CommandTarget.getCommandTarget(origin, bag, name)

proc convertArgToBlock(self: MinecraftObjectLayer, origin: CommandOrigin, bag: CommandPropertyBag, name: string): Block {.impl: "minecraftobjectlayer_convertArgToBlock".} =
  var text = Util.EMPTY_STRING
  let json = bag.bag.json
  if not json.isNull() and json.isObject():
    let value = json[name]
    if value.isString():
      text = value.asString("")
  Block.lookupByName(text, true)

proc convertArgToEntityType(self: MinecraftObjectLayer, origin: CommandOrigin, bag: CommandPropertyBag, name: string): int32 {.impl: "minecraftobjectlayer_convertArgToEntityType".} =
  var text = Util.EMPTY_STRING
  let json = bag.bag.json
  if not json.isNull() and json.isObject():
    let value = json[name]
    if value.isString():
      text = value.asString("")
  cast[int32](GlobalScope.entityTypeFromString(Util.toLower(text)))

proc convertArgToEntity(self: MinecraftObjectLayer, origin: CommandOrigin, bag: CommandPropertyBag, name: string): Entity {.impl: "minecraftobjectlayer_convertArgToEntity".} =
  let json = bag.bag.json
  if not json.isNull() and json.isObject():
    let value = json[name]
    if value.isInt():
      let id = value.asInt64(0)
      if id != -1:
        let level = origin.getLevel()
        if level != nil:
          result = level.fetchEntity(EntityUniqueID(id: id), false)

proc getBlock(self: MinecraftObjectLayer, region: BlockSource, pos: BlockPos): FullBlock {.impl: "minecraftobjectlayer_getBlock".} =
  region.getBlockAndData(pos)

proc setBlock(self: MinecraftObjectLayer, region: BlockSource, pos: BlockPos, blockId: BlockID, data: uint8): bool {.impl: "minecraftobjectlayer_setBlock".} =
  self.setBlock(region, pos, FullBlock(id: blockId, data: data))

proc setBlock(self: MinecraftObjectLayer, region: BlockSource, pos: BlockPos, blk: FullBlock): bool {.impl: "minecraftobjectlayer_setBlockV2".} =
  var full = blk
  if full.id.value == Block.mSkull.blockId.value:
    discard region.setBlockAndData(pos, FullBlock(id: full.id, data: full.data), 4, nil)
    let entity = region.getBlockEntity(pos)
    if entity != nil:
      entity.setChanged()
      SkullBlockEntity(entity).setSkullType(int32(full.data))
      SkullBlockEntity(entity).setRotation(0)
      full.data = 1
      discard region.setBlockAndData(pos, FullBlock(id: full.id, data: 1), 3, nil)
      return true
    return false
  region.setBlockAndData(pos, full, 3, nil)

proc destroyBlock(self: MinecraftObjectLayer, region: BlockSource, pos: BlockPos, dropResources: bool): bool {.impl: "minecraftobjectlayer_destroyBlock".} =
  region.getLevel2().destroyBlock(region, pos, dropResources)

proc spawnEntityAt(self: MinecraftObjectLayer, region: BlockSource, pos: BlockPos, entityType: EntityType, outId: var EntityUniqueID): Entity {.impl: "minecraftobjectlayer_spawnEntityAt".} =
  let level = region.getLevel2()
  let created = EntityFactory.createSummonedEntity(initEntityDefinitionIdentifier(entityType), nil, initVec3(pos))
  if created == nil:
    return nil
  if created.isAutonomous():
    result = level.addAutonomousEntity(region, created)
  elif created.isGlobal():
    result = level.addGlobalEntity(region, created)
  else:
    result = level.addEntity(region, created)
  if result != nil:
    outId = result.getUniqueID()
    if EntityClassTree.isMob(entityType) or EntityClassTree.isMobLegacy(entityType):
      result.setPersistent()

proc getEntityName(self: MinecraftObjectLayer, entity: Entity): string {.impl: "minecraftobjectlayer_getEntityName".} =
  if EntityClassTree.isInstanceOf(entity, EntityType(0x40)):
    return ItemEntity(entity).item.getName()
  result = entity.getNameTag()
  if result.len != 0:
    return
  result = I18n.get("entity." & GlobalScope.entityTypeToString(EntityType(entity.getEntityTypeId()), EntityTypeNamespaceRules(0)) & ".name")
