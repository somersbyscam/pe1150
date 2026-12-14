import api

proc construct(self: MinecartBlockCommandOrigin, region: BlockSource, minecartId: EntityUniqueID) {.impl: "minecartblockcommandorigin_construct".} =
  self.sourceId = NetworkIdentifier(guid: high(uint64), systemIndex: 0xffff, idType: 3)
  self.region = region
  self.pos = BlockPos(x: 0, y: 0, z: 0)
  self.minecartId = minecartId

proc getBlockPosition(self: MinecartBlockCommandOrigin): BlockPos {.impl: "minecartblockcommandorigin_getBlockPosition".} =
  initBlockPos(self.getWorldPosition())

proc getWorldPosition(self: MinecartBlockCommandOrigin): Vec3 {.impl: "minecartblockcommandorigin_getWorldPosition".} =
  let level = self.getLevel()
  if level != nil:
    let entity = level.fetchEntity(self.minecartId, false)
    if entity != nil and entity.getEntityTypeId() == 0x80064:
      return entity.getPos()
  Vec3()

proc getOriginType(self: MinecartBlockCommandOrigin): CommandOriginType {.impl: "minecartblockcommandorigin_getOriginType".} =
  cotMinecartBlock

proc toCommandOriginData(self: MinecartBlockCommandOrigin): CommandOriginData {.impl: "minecartblockcommandorigin_toCommandOriginData".} =
  result = initCommandOriginData()
  result.kind = self.getOriginType()

proc clone(self: MinecartBlockCommandOrigin): CommandOrigin {.impl: "minecartblockcommandorigin_clone".} =
  let res = newMinecartBlockCommandOrigin(self.region, self.minecartId)
  res.sourceId = self.sourceId
  res

proc getBlockEntity(self: MinecartBlockCommandOrigin): BlockEntity {.impl: "minecartblockcommandorigin_getBlockEntity".} =
  nil

proc getBaseCommandBlock(self: MinecartBlockCommandOrigin): ptr BaseCommandBlock {.impl: "minecartblockcommandorigin_getBaseCommandBlock".} =
  let level = self.getLevel()
  if level != nil:
    let entity = level.fetchEntity(self.minecartId, false)
    if entity != nil and entity.getCommandBlockComponent() != nil and entity.getEntityTypeId() == 0x80064:
      result = entity.getCommandBlockComponent().getBaseCommandBlock2()

proc destruct(self: MinecartBlockCommandOrigin) {.impl: "minecartblockcommandorigin_destruct".} =
  discard
