import api
import game/commands/commandstypes

proc construct(self: EntityCommandOrigin, entity: Entity) {.impl: "entitycommandorigin_construct".} =
  self.sourceId = NetworkIdentifier(guid: high(uint64), systemIndex: 0xffff, idType: 3)
  self.entityId = entity.getUniqueID()
  self.level = entity.getLevel()

proc getRequestId(self: EntityCommandOrigin): string {.impl: "entitycommandorigin_getRequestId".} =
  emptyGuid

proc getName(self: EntityCommandOrigin): string {.impl: "entitycommandorigin_getName".} =
  let entity = self.level.fetchEntity(self.entityId, false)
  if entity != nil:
    result = MinecraftObjectLayer().getEntityName(entity)

proc getBlockPosition(self: EntityCommandOrigin): BlockPos {.impl: "entitycommandorigin_getBlockPosition".} =
  initBlockPos(self.getWorldPosition())

proc getWorldPosition(self: EntityCommandOrigin): Vec3 {.impl: "entitycommandorigin_getWorldPosition".} =
  let entity = self.level.fetchEntity(self.entityId, false)
  if entity == nil:
    return Vec3()
  MinecraftObjectLayer().getFeetPos(entity)

proc getLevel(self: EntityCommandOrigin): Level {.impl: "entitycommandorigin_getLevel".} =
  self.level

proc getEntity(self: EntityCommandOrigin): Entity {.impl: "entitycommandorigin_getEntity".} =
  self.level.fetchEntity(self.entityId, false)

proc getRegion(self: EntityCommandOrigin): BlockSource {.impl: "entitycommandorigin_getRegion".} =
  let entity = self.level.fetchEntity(self.entityId, false)
  if entity != nil:
    result = entity.getRegion()

proc getPermissionsLevel(self: EntityCommandOrigin): CommandPermissionLevel {.impl: "entitycommandorigin_getPermissionsLevel".} =
  CommandPermissionLevel(0)

proc getOriginType(self: EntityCommandOrigin): CommandOriginType {.impl: "entitycommandorigin_getOriginType".} =
  cotEntity

proc toCommandOriginData(self: EntityCommandOrigin): CommandOriginData {.impl: "entitycommandorigin_toCommandOriginData".} =
  result = initCommandOriginData()
  result.kind = self.getOriginType()
  result.entityId = self.entityId

proc clone(self: EntityCommandOrigin): CommandOrigin {.impl: "entitycommandorigin_clone".} =
  let entity = self.level.fetchEntity(self.entityId, false)
  if entity != nil:
    let res = newEntityCommandOrigin(entity)
    res.setSourceId(self.sourceId)
    result = res

proc destruct(self: EntityCommandOrigin) {.impl: "entitycommandorigin_destruct".} =
  discard
