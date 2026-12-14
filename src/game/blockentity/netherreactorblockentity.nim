import api

proc construct(self: NetherReactorBlockEntity, pos: BlockPos) {.impl: "netherreactorblockentity_construct".} =
  construct(BlockEntity(self), betNetherReactor, pos, "NetherReactor")
  self.unk62 = false
  self.unk63 = false
  self.unk64 = 0

proc load(self: NetherReactorBlockEntity, tag: CompoundTag) {.impl: "netherreactorblockentity_load".} =
  BlockEntity_load(self, tag)
  self.unk62 = tag.getBoolean("IsInitialized")
  if self.unk62:
    self.unk64 = (self.unk64 and not 0xffff'i32) or int32(uint16(tag.getShort("Progress")))
    self.unk63 = tag.getBoolean("HasFinished")

proc save(self: NetherReactorBlockEntity, tag: CompoundTag): bool {.impl: "netherreactorblockentity_save".} =
  discard BlockEntity_save(self, tag)
  tag.putBoolean("IsInitialized", self.unk62)
  tag.putShort("Progress", cast[int16](self.unk64 and 0xffff))
  tag.putBoolean("HasFinished", self.unk63)
  true

proc destruct(self: NetherReactorBlockEntity) {.impl: "netherreactorblockentity_destruct".} =
  BlockEntity_destruct(self)
