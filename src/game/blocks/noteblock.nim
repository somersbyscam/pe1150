import gamemath
import api
from core/libm import exp2f

template circuitCreate(system: ptr CircuitSystem, pos: BlockPos, region: BlockSource, dir: int8, T: typedesc, make: untyped, typeId: uint64): untyped =
  block:
    var r: BaseCircuitComponent
    if not system.lockGraph:
      r = system[].createComponent(pos, dir, make)
      if not region.isNil:
        r.chunkPos = region.placeChunkPos
    else:
      r = system.sceneGraph.getComponent(pos, typeId)
      if r.isNil:
        r = system.sceneGraph.getFromPendingAdd(pos, typeId)
    T(r)

proc construct(self: NoteBlock, name: string, id: int32) {.impl: "noteblock_construct".} =
  construct(EntityBlock(self), name, id, Material.getMaterial(MaterialType(2)))
  self.blockEntityType = BlockEntityType(0xb)

proc onLoaded(self: NoteBlock, a0: BlockSource, a1: BlockPos) {.impl: "noteblock_onLoaded".} =
  if not a0.getLevel2().isClientSide():
    let system = a0.getDimension2().getCircuitSystem()
    let c = circuitCreate(system, a1, a0, 0, ConsumerComponent, newConsumerComponent(), 0x43534343'u64)
    if not c.isNil:
      c.propagatePower = true

proc onPlace(self: NoteBlock, a0: BlockSource, a1: BlockPos) {.impl: "noteblock_onPlace".} =
  Block_onPlace(self, a0, a1)
  self.onLoaded(a0, a1)

proc onRedstoneUpdate(self: NoteBlock, a0: BlockSource, a1: BlockPos, a2: int32, a3: bool) {.impl: "noteblock_onRedstoneUpdate".} =
  if not a3:
    let be = a0.getBlockEntity(a1)
    if not be.isNil and ord(be.getType()) == 0xb:
      let on = 0 < a2
      if MusicBlockEntity(be).powered != on:
        if on:
          MusicBlockEntity(be).playNote(a0, a1)
        MusicBlockEntity(be).powered = on

proc use(self: NoteBlock, player: Player, pos: BlockPos): bool {.impl: "noteblock_use".} =
  if not player.getRegion().getLevel2().isClientSide():
    let be = player.getRegion().getBlockEntity(pos)
    if not be.isNil and ord(be.getType()) == 0xb:
      MusicBlockEntity(be).tune()
      MusicBlockEntity(be).playNote(player.getRegion(), pos)
  true

proc attack(self: NoteBlock, player: Player, pos: BlockPos): bool {.impl: "noteblock_attack".} =
  if not player.getRegion().getLevel2().isClientSide():
    let be = player.getRegion().getBlockEntity(pos)
    if not be.isNil and ord(be.getType()) == 0xb:
      MusicBlockEntity(be).playNote(player.getRegion(), pos)
  true

proc getSoundName(self: NoteBlock, a0: int32): string {.impl: "noteblock_getSoundName".} =
  var i = a0
  if i < 0 or int32(NoteBlock.soundNames.len) <= i:
    i = 0
  "note." & NoteBlock.soundNames[i]

proc getPitch(self: NoteBlock, a0: int32): float32 {.impl: "noteblock_getPitch".} =
  exp2f(float32(a0 - 12) * 0.083333336'f32)

proc triggerEvent(self: NoteBlock, a0: BlockSource, a1: BlockPos, a2: int32, a3: int32) {.impl: "noteblock_triggerEvent".} =
  let p = initVec3(a1)
  let level = a0.getLevel2()
  level.broadcastSoundEvent(a0, LevelSoundEvent(0x48), p, a2 and 0xff, EntityType(a3), false, false)
  let pp = Vec3(x: p.x + 0.5'f32, y: p.y + 1.2'f32, z: 0.5'f32 + p.z)
  let dir = Vec3(x: float32(a3) * 0.0416666679084301'f32, y: 0, z: 0)
  discard level.addParticle(ParticleType(0x24), pp, dir, 0)

proc destruct(self: NoteBlock) {.impl: "noteblock_destruct".} =
  Block_destruct(self)

proc isInteractiveBlock(self: NoteBlock): bool {.impl: "noteblock_isInteractiveBlock".} =
  true
