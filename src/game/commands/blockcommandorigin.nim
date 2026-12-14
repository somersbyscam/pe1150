import api
import game/commands/commandstypes

proc construct(self: BlockCommandOrigin, region: BlockSource, pos: BlockPos) {.impl: "blockcommandorigin_construct".} =
  self.sourceId = NetworkIdentifier(guid: high(uint64), systemIndex: 0xffff, idType: 3)
  self.region = region
  self.pos = pos

proc getRequestId(self: BlockCommandOrigin): string {.impl: "blockcommandorigin_getRequestId".} =
  emptyGuid

proc getName(self: BlockCommandOrigin): string {.impl: "blockcommandorigin_getName".} =
  let commandBlock = self.getBaseCommandBlock()
  if commandBlock == nil:
    return I18n.get("commandBlock.genericName")
  let name = commandBlock[].getName()
  if name.len != 0:
    return name
  I18n.get("commandBlock.shortName")

proc getBlockPosition(self: BlockCommandOrigin): BlockPos {.impl: "blockcommandorigin_getBlockPosition".} =
  self.pos

proc getWorldPosition(self: BlockCommandOrigin): Vec3 {.impl: "blockcommandorigin_getWorldPosition".} =
  initVec3(self.pos)

proc getLevel(self: BlockCommandOrigin): Level {.impl: "blockcommandorigin_getLevel".} =
  self.region.getLevel2()

proc getEntity(self: BlockCommandOrigin): Entity {.impl: "blockcommandorigin_getEntity".} =
  nil

proc getRegion(self: BlockCommandOrigin): BlockSource {.impl: "blockcommandorigin_getRegion".} =
  self.region

proc getPermissionsLevel(self: BlockCommandOrigin): CommandPermissionLevel {.impl: "blockcommandorigin_getPermissionsLevel".} =
  CommandPermissionLevel(1)

proc getOriginType(self: BlockCommandOrigin): CommandOriginType {.impl: "blockcommandorigin_getOriginType".} =
  cotBlock

proc toCommandOriginData(self: BlockCommandOrigin): CommandOriginData {.impl: "blockcommandorigin_toCommandOriginData".} =
  result = initCommandOriginData()
  result.kind = self.getOriginType()

proc clone(self: BlockCommandOrigin): CommandOrigin {.impl: "blockcommandorigin_clone".} =
  let res = newBlockCommandOrigin(self.region, self.pos)
  res.sourceId = self.sourceId
  res

proc getBlockEntity(self: BlockCommandOrigin): BlockEntity {.impl: "blockcommandorigin_getBlockEntity".} =
  let blockEntity = self.region.getBlockEntity(self.pos)
  if blockEntity != nil and blockEntity.isType(BlockEntityType(0x1a)):
    result = blockEntity

proc getBaseCommandBlock(self: BlockCommandOrigin): ptr BaseCommandBlock {.impl: "blockcommandorigin_getBaseCommandBlock".} =
  let blockEntity = self.getBlockEntity()
  if blockEntity != nil:
    result = addr CommandBlockEntity(blockEntity).getBaseCommandBlock2()

proc destruct(self: BlockCommandOrigin) {.impl: "blockcommandorigin_destruct".} =
  discard
