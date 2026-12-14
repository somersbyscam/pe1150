import api

proc construct(self: MusicBlockEntity, pos: BlockPos) {.impl: "musicblockentity_construct".} =
  construct(BlockEntity(self), betMusic, pos, "Music")
  self.note = 0

proc save(self: MusicBlockEntity, tag: CompoundTag): bool {.impl: "musicblockentity_save".} =
  result = BlockEntity_save(self, tag)
  tag.putByte("note", self.note)

proc load(self: MusicBlockEntity, tag: CompoundTag) {.impl: "musicblockentity_load".} =
  BlockEntity_load(self, tag)
  self.note = tag.getByte("note")
  self.note = if self.note < 0x19: self.note else: 0x18

proc tune(self: MusicBlockEntity) {.impl: "musicblockentity_tune".} =
  self.note = uint8((uint32(self.note) + 1) mod 25)
  self.setChanged()

proc playNote(self: MusicBlockEntity, region: BlockSource, pos: BlockPos) {.impl: "musicblockentity_playNote".} =
  let above = BlockPos(x: pos.x, y: pos.y +% 1, z: pos.z)
  if region.getBlockID(above).value == Block.mAir.blockId.value:
    let mat = region.getBlock(BlockPos(x: pos.x, y: pos.y -% 1, z: pos.z)).getMaterial()
    var instrument = int32(mat.isType(MaterialType(3)))
    if mat.isType(MaterialType(0xe)):
      instrument = 2
    if mat.isType(MaterialType(0x10)):
      instrument = 3
    if mat.isType(MaterialType(2)):
      instrument = 4
    region.blockEvent(pos, instrument, int32(self.note))

proc destruct(self: MusicBlockEntity) {.impl: "musicblockentity_destruct".} =
  BlockEntity_destruct(self)
