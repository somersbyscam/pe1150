import api
import game/entity/entitytypes

proc init(self: ContainerManagerModel) {.impl: "containermanagermodel_init".} =
  discard

proc disposeManagerModel(owner: pointer) {.nimcall, raises: [], gcsafe.} =
  {.cast(gcsafe).}:
    ContainerManagerModel_destruct(cast[ContainerManagerModel](owner))

proc construct(self: ContainerManagerModel, containerId: ContainerID, player: Player) {.impl: "containermanagermodel_construct".} =
  self.releaseLink = ReleaseLink(owner: cast[pointer](self), release: disposeManagerModel)
  self.player = player
  self.containerId = containerId
  self.containerType = ContainerType(-9)
  ContainerManagerModel_init(self)

proc destruct(self: ContainerManagerModel) {.impl: "containermanagermodel_destruct".} =
  self.releaseLink.owner = nil
  for model in self.containers.values:
    model.releaseResources()
  self.containers.clear()

proc tick(self: ContainerManagerModel, ticks: int32) {.impl: "containermanagermodel_tick".} =
  for model in self.containers.values:
    if model != nil:
      model.tick(ticks)

proc getContainerId(self: ContainerManagerModel): ContainerID {.impl: "containermanagermodel_getContainerId".} =
  self.containerId

proc setContainerId(self: ContainerManagerModel, id: ContainerID) {.impl: "containermanagermodel_setContainerId".} =
  self.containerId = id

proc getContainerType(self: ContainerManagerModel): ContainerType {.impl: "containermanagermodel_getContainerType".} =
  self.containerType

proc setContainerType(self: ContainerManagerModel, containerType: ContainerType) {.impl: "containermanagermodel_setContainerType".} =
  self.containerType = containerType

proc grantExperience(self: ContainerManagerModel, amount: int32) {.impl: "containermanagermodel_grantExperience".} =
  ExperienceOrb.spawnOrbs(self.player.getRegion(), self.player.getPos(), amount, ExperienceOrbDropType(0), self.player)

proc isValid(self: ContainerManagerModel, distance: float32): bool {.impl: "containermanagermodel_isValid".} =
  for model in self.containers.values:
    if not model.isValid():
      return false
  true

proc getBlockName(self: ContainerManagerModel, pos: BlockPos): string {.impl: "containermanagermodel_getBlockName".} =
  let blockEntity = self.player.getRegion().getBlockEntity(pos)
  if blockEntity == nil:
    return ""
  blockEntity.getDisplayName()

proc getEntityName(self: ContainerManagerModel, id: EntityUniqueID): string {.impl: "containermanagermodel_getEntityName".} =
  let entity = self.player.getLevel().fetchEntity(id, false)
  if entity == nil:
    return ""
  result = entity.getNameTag()
  if result.len == 0:
    result = GlobalScope.entityTypeToLocString(EntityType(entity.getEntityTypeId()), EntityTypeNamespaceRules(0))

proc debitPlayerXP(self: ContainerManagerModel, levels: int32) {.impl: "containermanagermodel_debitPlayerXP".} =
  if not self.player.abilities.getBool(Abilities.INSTABUILD):
    self.player.addLevels(0'i32 -% levels)

proc getPlayerXP(self: ContainerManagerModel): int32 {.impl: "containermanagermodel_getPlayerXP".} =
  self.player.getPlayerLevel()

proc isCreativeMode(self: ContainerManagerModel): bool {.impl: "containermanagermodel_isCreativeMode".} =
  self.player.abilities.getBool(Abilities.INSTABUILD)

proc isClientSide(self: ContainerManagerModel): bool {.impl: "containermanagermodel_isClientSide".} =
  self.player.getLevel().isClientSide()

proc getContainers(self: ContainerManagerModel): var HashMap[string, ContainerModel] {.impl: "containermanagermodel_getContainers".} =
  self.containers

proc getPlayer(self: ContainerManagerModel): Player {.impl: "containermanagermodel_getPlayer".} =
  self.player

proc addContainer(self: ContainerManagerModel, model: ContainerModel) {.impl: "containermanagermodel_addContainer".} =
  self.containers[model.getContainerStringName()] = model
