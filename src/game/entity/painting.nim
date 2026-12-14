import api

proc construct(self: Painting, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "painting_construct".} =
  construct(HangingEntity(self), definitions, identifier)
  self.motive = nil
  self.unkf4 = 0x24

proc construct(self: Painting, region: BlockSource) {.impl: "painting_constructV2".} =
  construct(HangingEntity(self), region, "painting")
  self.motive = nil
  discard Painting_placeHangingEntity(self, region, 0)
  self.unkf4 = 0x24

proc construct(self: Painting, region: BlockSource, pos: BlockPos, dir: int32) {.impl: "painting_constructV3".} =
  construct(HangingEntity(self), region, "painting", pos, dir)
  self.motive = nil
  discard Painting_placeHangingEntity(self, region, dir)
  self.unkf4 = 0x24

proc construct(self: Painting, region: BlockSource, pos: BlockPos, dir: int32, motiveName: string) {.impl: "painting_constructV4".} =
  construct(HangingEntity(self), region, "painting", pos, dir)
  self.motive = nil
  self.motive = Motive.getMotiveByName(motiveName)
  self.setDir(dir)
  self.unkf4 = 0x24

proc addAdditionalSaveData(self: Painting, a0: CompoundTag) {.impl: "painting_addAdditionalSaveData".} =
  if self.motive != nil:
    a0.putString("Motive", self.motive[].getName())
  HangingEntity_addAdditionalSaveData(self, a0)

proc readAdditionalSaveData(self: Painting, a0: CompoundTag) {.impl: "painting_readAdditionalSaveData".} =
  self.motive = Motive.getMotiveByName(a0.getString("Motive"))
  HangingEntity_readAdditionalSaveData(self, a0)
  self.setDir(self.dir)

proc getWidth(self: Painting): int32 {.impl: "painting_getWidth".} =
  if self.motive == nil:
    return 0x10
  self.motive[].getWidth()

proc getHeight(self: Painting): int32 {.impl: "painting_getHeight".} =
  if self.motive == nil:
    return 0x10
  self.motive[].getHeight()

proc getAddPacket(self: Painting): Packet {.impl: "painting_getAddPacket".} =
  newAddPaintingPacket(self)

proc dropItem(self: Painting) {.impl: "painting_dropItem".} =
  if self.getLevel().getGameRules().getBool("doentitydrops"):
    discard self.spawnAtLocation(int32(Item.mPainting.id), 1)

proc getEntityTypeId(self: Painting): int32 {.impl: "painting_getEntityTypeId".} =
  0x400053

proc getShadowRadius(self: Painting): float32 {.impl: "painting_getShadowRadius".} =
  0

proc isPickable(self: Painting): bool {.impl: "painting_isPickable".} =
  true

proc getCurrentMotive(self: Painting): ptr Motive {.impl: "painting_getCurrentMotive".} =
  self.motive

proc remove(self: Painting) {.impl: "painting_remove".} =
  self.getLevel().broadcastLevelEvent(LevelEvent(0x411), self.getPos(), 0, nil)
  self.getLevel().broadcastLevelEvent(LevelEvent(0x7d1), self.getPos(), int32(Item.mPainting.id), nil)
  Entity_remove(self)

proc placeHangingEntity(self: Painting, region: BlockSource, dir: int32): bool {.impl: "painting_placeHangingEntity".} =
  if not HangingEntity_placeHangingEntity(self, region, dir):
    return false
  var candidates: seq[ptr Motive]
  var maxArea = 0'i32
  for m in Motive.getAllMotivesAsList():
    if m[].isPublic():
      self.motive = m
      self.setDir(dir)
      if self.wouldSurvive(region):
        if maxArea <= m[].getHeight() * m[].getWidth():
          candidates.add m
          maxArea = m[].getHeight() * m[].getWidth()
  var chosen: ptr Motive
  if candidates.len == 0:
    chosen = Motive.mDefaultImage
  else:
    var kept: seq[ptr Motive]
    for m in candidates:
      if not (m[].getHeight() * m[].getWidth() < maxArea):
        kept.add m
    var pick = 0'u32
    if kept.len != 0:
      pick = region.getLevel2().getRandom().genrand_int32() mod uint32(kept.len)
    chosen = kept[int(pick)]
  self.motive = chosen
  self.setDir(dir)
  self.wouldSurvive(region)

proc destruct(self: Painting) {.impl: "painting_destruct".} =
  Entity_destruct(self)
