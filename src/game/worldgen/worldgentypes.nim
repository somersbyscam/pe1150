import api

type
  LayerScratch* = object

    pad*: array[10, int32]
    a*: array[576, int32]
    b*: array[576, int32]

proc initLayerData*(s: var LayerScratch): LayerData {.inline.} =
  LayerData(front: addr s.a[0], back: addr s.b[0])

proc at*(d: LayerData, i: int): int32 {.inline.} =
  cast[ptr UncheckedArray[int32]](d.front)[i]

proc setSeed*(r: var Random, seed: uint32) =
  r.seed = seed
  r.mt[0] = seed
  for i in 1 ..< 624:
    r.mt[i] = 1812433253'u32 * (r.mt[i - 1] xor (r.mt[i - 1] shr 30)) + uint32(i)
  r.mti = 624
  r.haveNextNextGaussian = false
  r.nextNextGaussian = 0
  r.initedIdx = 624

proc nextU*(r: var Random): uint32 {.inline.} = r.genrand_int32()

proc nextInt*(r: var Random, n: int32): int32 {.inline.} =
  if n == 0: 0'i32 else: cast[int32](r.genrand_int32() mod cast[uint32](n))

proc nextFloat*(r: var Random): float32 {.inline.} =
  float32(float64(r.genrand_int32()) * 2.3283064365386963e-10)

proc makeFullBlock*(id: BlockID, data: uint8 = 0): FullBlock {.inline.} = FullBlock(id: id, data: data)
proc makeFullBlock*(b: Block, data: uint8 = 0): FullBlock {.inline.} = FullBlock(id: b.blockId, data: data)

proc makeBlockPos*(x, y, z: int32): BlockPos {.inline.} = BlockPos(x: x, y: y, z: z)

proc isId*(id: BlockID, b: Block): bool {.inline.} = id.value == b.blockId.value

template rawInt*(x: untyped): int32 = int32(x)

proc scatter8*(random: var Random, pos: BlockPos): BlockPos =
  let r1 = random.genrand_int32()
  let r2 = random.genrand_int32()
  let r3 = random.genrand_int32()
  let r4 = random.genrand_int32()
  let r5 = random.genrand_int32()
  let r6 = random.genrand_int32()
  BlockPos(x: cast[int32]((r5 and 7) - (r6 and 7)) + pos.x,
    y: cast[int32]((r3 and 3) - (r4 and 3)) + pos.y,
    z: cast[int32]((r1 and 7) - (r2 and 7)) + pos.z)

proc volBlocks*(v: BlockVolume): ptr UncheckedArray[uint8] {.inline.} =
  cast[ptr UncheckedArray[uint8]](v.blocks)

proc volData*(v: BlockVolume): ptr UncheckedArray[uint8] {.inline.} =
  cast[ptr UncheckedArray[uint8]](v.data)

proc initBlockVolume*(blocks: ptr uint8, blocksLen: int, data: ptr uint8, dataLen: int,
                      depth, height, width: int32): BlockVolume =
  BlockVolume(blocks: blocks,
    blocksEnd: cast[ptr uint8](cast[uint](blocks) + uint(blocksLen)),
    data: data,
    dataEnd: (if data == nil: nil else: cast[ptr uint8](cast[uint](data) + uint(dataLen))),
    depth: depth, height: height, width: width)
