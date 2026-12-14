import api
import game/blockentity/blockentitycontainer

proc construct(self: MobSpawnerBlockEntity, pos: BlockPos) {.impl: "mobspawnerblockentity_construct".} =
  construct(BlockEntity(self), betMobSpawner, pos, "MobSpawner")
  self.spawner = newDefaultMobSpawner(self)
  self.rendererId = BlockEntityRendererId(3)

proc load(self: MobSpawnerBlockEntity, tag: CompoundTag) {.impl: "mobspawnerblockentity_load".} =
  BlockEntity_load(self, tag)
  self.spawner.load(tag)

proc save(self: MobSpawnerBlockEntity, tag: CompoundTag): bool {.impl: "mobspawnerblockentity_save".} =
  result = BlockEntity_save(self, tag)
  if result:
    self.spawner.save(tag)

proc tick(self: MobSpawnerBlockEntity, region: BlockSource) {.impl: "mobspawnerblockentity_tick".} =
  BlockEntity_tick(self, region)
  self.spawner.tick(region)

proc getUpdatePacket(self: MobSpawnerBlockEntity, region: BlockSource): Packet {.impl: "mobspawnerblockentity_getUpdatePacket".} =
  discard self.spawner.getDisplayEntity(region)
  let tag = newCompoundTag()
  discard self.save(tag)
  updatePacket(self.position, tag)

proc onUpdatePacket(self: MobSpawnerBlockEntity, tag: CompoundTag, region: BlockSource) {.impl: "mobspawnerblockentity_onUpdatePacket".} =
  self.load(tag)

proc getSpawner(self: MobSpawnerBlockEntity): BaseMobSpawner {.impl: "mobspawnerblockentity_getSpawner".} =
  self.spawner

proc destruct(self: MobSpawnerBlockEntity) {.impl: "mobspawnerblockentity_destruct".} =
  self.spawner = nil
  BlockEntity_destruct(self)
