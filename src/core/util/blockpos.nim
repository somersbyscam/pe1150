import gamemath
import api

proc toString(self: BlockPos): string {.impl: "blockpos_toString".} =
  "Pos(" & $self.x & "," & $self.y & "," & $self.z & ")"

proc construct(self: var BlockPos, v: Vec3) {.impl: "blockpos_construct".} =
  self.x = ftoi(floor(v.x))
  self.y = ftoi(floor(v.y))
  self.z = ftoi(floor(v.z))

proc construct(self: var BlockPos, x: float32, y: float32, z: float32) {.impl: "blockpos_constructV2".} =
  self.x = ftoi(floor(x))
  self.y = ftoi(floor(y))
  self.z = ftoi(floor(z))

proc construct(self: var BlockPos, cp: ChunkPos, y: int32) {.impl: "blockpos_constructV3".} =
  self.x = cp.x shl 4
  self.y = y
  self.z = cp.z shl 4

proc neighbor(self: BlockPos, face: int8): BlockPos {.impl: "blockpos_neighbor".} =
  if face < 0 or face > 5:
    return self
  let d = Facing.dIRECTION[face]
  BlockPos(x: d.x +% self.x, y: d.y +% self.y, z: d.z +% self.z)

proc center(self: BlockPos): Vec3 {.impl: "blockpos_center".} =
  Vec3(x: float32(self.x) + 0.5'f32, y: float32(self.y) + 0.5'f32, z: float32(self.z) + 0.5'f32)

proc relative(self: BlockPos, face: int8, steps: int32): BlockPos {.impl: "blockpos_relative".} =
  let dx = if face == 4: -1'i32 elif face == 5: 1'i32 else: 0'i32
  let dy = if face == 0: -1'i32 elif face == 1: 1'i32 else: 0'i32
  let dz = if face == 2: -1'i32 elif face == 3: 1'i32 else: 0'i32
  BlockPos(x: dx *% steps +% self.x, y: dy *% steps +% self.y, z: dz *% steps +% self.z)

proc randomSeed(self: BlockPos): int32 {.impl: "blockpos_randomSeed".} =
  let h = (cast[uint32](self.z) * 0x6ebfff5'u32) xor (cast[uint32](self.x) * 0x2fc20f'u32) xor cast[uint32](self.y)
  cast[int32]((h * 0x285b825'u32 + 0xb'u32) * h)

proc randomFloat(self: BlockPos): float32 {.impl: "blockpos_randomFloat".} =
  let h = (cast[uint32](self.z) * 0x6ebfff5'u32) xor (cast[uint32](self.x) * 0x2fc20f'u32) xor cast[uint32](self.y)
  float32(((h * 0x285b825'u32 + 0xb'u32) * h) shr 16) * 1.5259022e-05'f32
