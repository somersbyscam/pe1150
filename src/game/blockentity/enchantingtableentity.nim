import gamemath
import api
import game/blockentity/blockentitycontainer

proc construct(self: EnchantingTableEntity, pos: BlockPos) {.impl: "enchantingtableentity_construct".} =
  construct(BlockEntity(self), betEnchantTable, pos, "enchanting_table")
  self.bookSpread = 0
  self.bookSpreadPrev = 0
  self.bookRot = 0
  self.bookRotPrev = 0
  self.tRot = 0
  self.pageFlip = 0
  self.pageFlipPrev = 0
  self.flipT = 0
  self.flipA = 0
  self.time = 0
  self.name = ""
  self.rendererId = BlockEntityRendererId(5)

proc tick(self: EnchantingTableEntity, region: BlockSource) {.impl: "enchantingtableentity_tick".} =
  self.bookSpreadPrev = self.bookSpread
  self.bookRotPrev = self.bookRot
  let half = initBlockPos(Vec3(x: 0.5'f32, y: 0.5'f32, z: 0.5'f32))
  let center = initVec3(BlockPos(x: half.x +% self.position.x, y: half.y +% self.position.y, z: half.z +% self.position.z))
  let player = region.getDimension2().getNearestPlayer(center.x, center.y, center.z, 3.0'f32)
  if player == nil:
    self.tRot = self.tRot + 0.02'f32
    self.bookSpread = self.bookSpread + -0.1'f32
  else:
    let p = player.getPos()
    self.tRot = float32(arctan2(float64((-0.5'f32 + p.z) - center.z), float64((p.x + -0.5'f32) - center.x)))
    self.bookSpread = self.bookSpread + 0.1'f32
    if not (self.bookSpread >= 0.5'f32) or Math.random(40) == 0:
      let before = self.flipT
      while true:
        let a = Math.random(4)
        let b = Math.random(4)
        self.flipT = float32(a - b) + self.flipT
        if zfNe(before, self.flipT):
          break
  let pi = Math.PI
  var rot = self.bookRot
  if pi <= rot:
    while true:
      rot = rot - (pi + pi)
      if not (pi <= rot):
        break
    self.bookRot = rot
  let negPi = -pi
  if not (rot >= negPi):
    while true:
      rot = rot + (pi + pi)
      if rot >= negPi:
        break
    self.bookRot = rot
  var target = self.tRot
  if not (pi > target):
    while true:
      target = target - (pi + pi)
      if not (pi <= target):
        break
    self.tRot = target
  if not (target >= negPi):
    while true:
      target = target + (pi + pi)
      if target >= negPi:
        break
    self.tRot = target
  var diff = target - rot
  if pi <= diff:
    while true:
      diff = diff - (pi + pi)
      if not (pi <= diff):
        break
  if not (diff >= negPi):
    while true:
      diff = diff + (pi + pi)
      if diff >= negPi:
        break
  self.bookRot = rot + diff * 0.4'f32
  let spread = self.bookSpread
  var floorSpread = 0.0'f32
  floorSpread = maxss(0.0'f32, spread)
  self.bookSpread = if 1.0'f32 < spread: 1.0'f32 else: floorSpread
  self.time = self.time +% 1
  let flip = self.pageFlip
  self.pageFlipPrev = flip
  let delta = (self.flipT - flip) * 0.4'f32
  var clamped = delta
  clamped = maxss(delta, -0.2'f32)
  let limited = if 0.2'f32 < delta: 0.2'f32 else: clamped
  let nextA = (limited - self.flipA) * 0.9'f32 + self.flipA
  self.flipA = nextA
  self.pageFlip = nextA + flip

proc getUpdatePacket(self: EnchantingTableEntity, region: BlockSource): Packet {.impl: "enchantingtableentity_getUpdatePacket".} =
  let tag = newCompoundTag()
  discard self.save(tag)
  updatePacket(self.position, tag)

proc onUpdatePacket(self: EnchantingTableEntity, tag: CompoundTag, region: BlockSource) {.impl: "enchantingtableentity_onUpdatePacket".} =
  self.load(tag)

proc load(self: EnchantingTableEntity, tag: CompoundTag) {.impl: "enchantingtableentity_load".} =
  BlockEntity_load(self, tag)
  if tag.contains("CustomName"):
    self.name = tag.getString("CustomName")

proc save(self: EnchantingTableEntity, tag: CompoundTag): bool {.impl: "enchantingtableentity_save".} =
  if not BlockEntity_save(self, tag):
    return false
  if self.name.len != 0:
    tag.putString("CustomName", self.name)
  true

proc getName(self: EnchantingTableEntity): string {.impl: "enchantingtableentity_getName".} =
  if self.name.len == 0:
    "tile.enchanting_table.name"
  else:
    self.name
proc destruct(self: EnchantingTableEntity) {.impl: "enchantingtableentity_destruct".} =
  self.name = ""
  BlockEntity_destruct(self)
