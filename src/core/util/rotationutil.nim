import api

func `-%`(v: int32): int32 = 0'i32 -% v

proc getRotated(T: typedesc[RotationUtil], a: Rotation, b: Rotation): Rotation {.impl: "rotationutil_getRotated".} =
  Rotation(((uint32(ord(b)) + uint32(ord(a))) * 0x5a'u32 mod 0x168'u32) div 0x5a'u32)

proc rotate(T: typedesc[RotationUtil], rotation: Rotation, face: int8): int8 {.impl: "rotationutil_rotate".} =
  result = face
  if cast[uint32](int32(face) - 2) < 4'u32:
    case rotation
    of rot90: result = Facing.getClockWise(face)
    of rot270: result = Facing.getCounterClockWise(face)
    of rot180: result = Facing.getOpposite(face)
    else: discard

proc rotate(T: typedesc[RotationUtil], pos: BlockPos, rotation: Rotation): BlockPos {.impl: "rotationutil_rotateV2".} =
  case rotation
  of rot90: BlockPos(x: -%pos.z, y: pos.y, z: pos.x)
  of rot180: BlockPos(x: -%pos.x, y: pos.y, z: -%pos.z)
  of rot270: BlockPos(x: pos.z, y: pos.y, z: -%pos.x)
  else: pos
