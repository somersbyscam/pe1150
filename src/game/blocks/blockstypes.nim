import api

func blockStateValue*(st: BlockState, data: uint8): uint32 =
  (uint32(data) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))

func blockStateInsert*(st: BlockState, data: uint8, value: uint32): uint8 =
  (not uint8(st.getMask() and 0xff) and data) or uint8((value shl ((st.endBit + 1'u32 - st.numBits) and 0x1f)) and 0xff)

proc stateValue*(blk: Block, state: int32, data: uint8): uint32 =
  blockStateValue(blk.getBlockState(BlockStateBlockStates(state)), data)

func blockStateShift*(st: BlockState, value: uint32): uint8 =
  uint8((value shl ((st.endBit + 1'u32 - st.numBits) and 0x1f)) and 0xff)

proc stateWith*(blk: Block, state: int32, data: uint8, value: uint32): uint8 =
  blockStateInsert(blk.getBlockState(BlockStateBlockStates(state)), data, value)

proc stateBool*(blk: Block, state: int32, data: uint8): bool =
  blk.getBlockState(BlockStateBlockStates(state)).getBool(data)

template createCircuit*(system: ptr CircuitSystem, pos: BlockPos, region: BlockSource, dir: int8, T: typedesc, make: untyped, typeId: uint64): untyped =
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

proc facingOffset*(face: int32): BlockPos =
  case face and 7
  of 6: BlockPos(x: 0, y: 0, z: 0)
  of 7: BlockPos(x: cast[int32](0xbf800000'u32), y: 0, z: 0)
  else: Facing.dIRECTION[face and 7]

const dyeMapColors* = [
  Color(r: 1.0'f32, g: 1.0'f32, b: 1.0'f32, a: 0.0'f32),
  Color(r: 0.847058892250061'f32, g: 0.49803924560546875'f32, b: 0.20000001788139343'f32, a: 0.0'f32),
  Color(r: 0.6980392336845398'f32, g: 0.2980392277240753'f32, b: 0.847058892250061'f32, a: 0.0'f32),
  Color(r: 0.40000003576278687'f32, g: 0.6000000238418579'f32, b: 0.847058892250061'f32, a: 0.0'f32),
  Color(r: 0.8980392813682556'f32, g: 0.8980392813682556'f32, b: 0.20000001788139343'f32, a: 0.0'f32),
  Color(r: 0.49803924560546875'f32, g: 0.8000000715255737'f32, b: 0.09803922474384308'f32, a: 0.0'f32),
  Color(r: 0.9490196704864502'f32, g: 0.49803924560546875'f32, b: 0.6470588445663452'f32, a: 0.0'f32),
  Color(r: 0.2980392277240753'f32, g: 0.2980392277240753'f32, b: 0.2980392277240753'f32, a: 0.0'f32),
  Color(r: 0.6000000238418579'f32, g: 0.6000000238418579'f32, b: 0.6000000238418579'f32, a: 0.0'f32),
  Color(r: 0.2980392277240753'f32, g: 0.49803924560546875'f32, b: 0.6000000238418579'f32, a: 0.0'f32),
  Color(r: 0.49803924560546875'f32, g: 0.24705883860588074'f32, b: 0.6980392336845398'f32, a: 0.0'f32),
  Color(r: 0.20000001788139343'f32, g: 0.2980392277240753'f32, b: 0.6980392336845398'f32, a: 0.0'f32),
  Color(r: 0.40000003576278687'f32, g: 0.2980392277240753'f32, b: 0.20000001788139343'f32, a: 0.0'f32),
  Color(r: 0.40000003576278687'f32, g: 0.49803924560546875'f32, b: 0.20000001788139343'f32, a: 0.0'f32),
  Color(r: 0.6000000238418579'f32, g: 0.20000001788139343'f32, b: 0.20000001788139343'f32, a: 0.0'f32),
  Color(r: 0.09803922474384308'f32, g: 0.09803922474384308'f32, b: 0.09803922474384308'f32, a: 0.0'f32)]

const dyeNames* = ["white", "orange", "magenta", "lightBlue", "yellow", "lime", "pink", "gray", "silver", "cyan", "purple", "blue", "brown", "green", "red", "black"]

proc facingPlacementData*(blk: Block, entity: Entity): int32 =
  let f = entity.getRotation().y * 0.011111111380159855'f32 + 0.5'f32
  let i = ftoi(f)
  let facing = case (i -% int32(f < float32(i))) and 3
    of 1: 5'i32
    of 2: 3'i32
    of 3: 4'i32
    else: 2'i32
  let st = blk.getBlockState(BlockStateBlockStates(0xf))
  discard st.getMask()
  (facing shl int32((st.endBit + 1'u32 - st.numBits) and 0x1f)) and 0xff

proc randUnit*(random: var Random): float32 =
  float32(float64(random.genrand_int32()) * 2.3283064365386963e-10)

proc pushEntitiesOutOf*(blk: Block, region: BlockSource, pos: BlockPos) =
  var buf = initAABB()
  discard blk.getAABB(region, pos, buf, 0, false, 0)
  for e in region.getEntities(nil, buf)[]:
    e.onOnewayCollision(buf)
