import api

template brv*(b: Brightness): uint8 =
  b.value

proc mkBr*(v: uint8): Brightness {.raises: [].} =
  Brightness(value: v)

proc invalidate*(p: var TickPtr) {.raises: [].} =
  p.entity = nil
  p.locked = false

proc seedRandom*(r: var Random, seed: uint32) {.raises: [].} =
  r.seed = seed
  r.mt[0] = seed
  for i in 1 ..< 624:
    r.mt[i] = (r.mt[i - 1] xor (r.mt[i - 1] shr 30)) * 0x6c078965'u32 + uint32(i)
  r.mti = 624
  r.haveNextNextGaussian = false
  r.nextNextGaussian = 0
  r.initedIdx = 624

proc nextFloat*(r: var Random): float32 {.inline, raises: [].} =
  float32(float64(r.genrand_int32()) * 2.3283064365386963e-10)

proc nextInt*(r: var Random, n: int32): int32 {.inline, raises: [].} =
  if n == 0: 0'i32 else: cast[int32](r.genrand_int32() mod cast[uint32](n))

proc nextUInt*(r: var Random, n: uint32): uint32 {.inline, raises: [].} =
  if n == 0: 0'u32 else: r.genrand_int32() mod n

func ffloor*(f: float32): int32 {.raises: [].} =
  result = ftoi(f)
  if f < float32(result):
    result = result -% 1

proc blockOf*(id: uint8): Block {.inline, raises: [].} =
  Block.mBlocks[id]

func v3*(p: BlockPos): Vec3 {.raises: [].} =
  Vec3(x: float32(p.x), y: float32(p.y), z: float32(p.z))

func scbX*(p: SubChunkBlockPos): int32 {.raises: [].} = int32(p.x)
func scbY*(p: SubChunkBlockPos): int32 {.raises: [].} = int32(p.y)
func scbZ*(p: SubChunkBlockPos): int32 {.raises: [].} = int32(p.z)
func mkScb*(x, y, z: int32): SubChunkBlockPos {.raises: [].} =
  SubChunkBlockPos(x: uint8(x and 0xff), y: uint8(y and 0xff), z: uint8(z and 0xff))

func gridBounds*(mn, mx: BlockPos, side: int32): Bounds {.raises: [].} =
  let y0 = if 0xff < mn.y: 0xff'i32 elif -1 < mn.y: mn.y else: 0'i32
  let y1 = if 0xff < mx.y: 0xff'i32 elif -1 < mx.y: mx.y else: 0'i32
  result.min = Pos(x: ashr(mn.x, 4), y: y0 div side, z: ashr(mn.z, 4))
  result.max = Pos(x: ashr(mx.x, 4), y: y1 div side, z: ashr(mx.z, 4))
  result.dim = Pos(x: result.max.x - result.min.x + 1, y: result.max.y - result.min.y + 1,
    z: result.max.z - result.min.z + 1)
  result.area = result.dim.z *% result.dim.x
  result.volume = result.area *% result.dim.y
  result.side = side

func gridInCircle(g: ChunkGridArea, p: Pos): bool {.raises: [].} =
  let dx = float32(p.x) - float32(g.bounds.max.x + g.bounds.min.x) * 0.5'f32
  let dy = float32(p.y) - float32(g.bounds.max.y + g.bounds.min.y) * 0.5'f32
  let dz = float32(p.z) - float32(g.bounds.max.z + g.bounds.min.z) * 0.5'f32
  let r = float32(g.bounds.dim.x) * 0.5'f32 + 1.7320508'f32
  not (dz * dz + dx * dx + dy * dy >= r * r)

proc gridStep(g: ChunkGridArea, p: var Pos) {.inline, raises: [].} =
  let wrapX = g.bounds.max.x <= p.x
  inc p.x
  if wrapX:
    p.x = g.bounds.min.x
    let wrapZ = g.bounds.max.z <= p.z
    inc p.z
    if wrapZ:
      p.z = g.bounds.min.z
      inc p.y

proc gridFill*(g: var ChunkGridArea) {.raises: [].} =
  var p = g.bounds.min
  let n = g.bounds.volume
  var i = 0'i32
  while i != n:
    if g.chunks[i].isNil and (not g.circle or gridInCircle(g, p)):
      g.chunks[i] = g.generate(p)
      if not g.add.isNil:
        g.add(g.chunks[i])
    inc i
    gridStep(g, p)

proc gridInit*(g: var ChunkGridArea, mn, mx: BlockPos, side: int32,
    generate: proc (pos: Pos): LevelChunk {.closure, raises: [].},
    destroy: proc (chunk: var LevelChunk) {.closure, raises: [].}, circle: bool,
    add: proc (chunk: var LevelChunk) {.closure, raises: [].}) {.raises: [].} =
  g.destroy = destroy
  g.generate = generate
  g.add = add
  g.bounds = gridBounds(mn, mx, side)
  g.chunks = @[]
  g.newChunks = @[]
  g.circle = circle
  if g.bounds.volume != 0:
    g.chunks.setLen(g.bounds.volume)
  if not generate.isNil:
    gridFill(g)

proc gridMoveOldChunks(g: var ChunkGridArea, nb: Bounds) {.raises: [].} =
  var p = g.bounds.min
  let n = g.bounds.volume
  var i = 0'i32
  while i != n:
    let c = g.chunks[i]
    if 0 < nb.area and not c.isNil and nb.min.x <= p.x and p.x <= nb.max.x and nb.min.y <= p.y and
        p.y <= nb.max.y and nb.min.z <= p.z and p.z <= nb.max.z and (not g.circle or gridInCircle(g, p)):
      g.newChunks[(p.y - nb.min.y) * nb.area + (p.z - nb.min.z) * nb.dim.x + (p.x - nb.min.x)] = c
      g.chunks[i] = nil
    inc i
    gridStep(g, p)

proc gridReleaseAll(g: var ChunkGridArea) {.raises: [].} =
  if not g.destroy.isNil:
    var i = 0
    while i < g.chunks.len:
      if not g.chunks[i].isNil:
        g.destroy(g.chunks[i])
      inc i

proc gridMove*(g: var ChunkGridArea, mn, mx: BlockPos) {.raises: [].} =
  let nb = gridBounds(mn, mx, g.bounds.side)
  if nb.min != g.bounds.min or nb.max != g.bounds.max or nb.dim != g.bounds.dim or nb.area != g.bounds.area or
      nb.volume != g.bounds.volume:
    g.newChunks.setLen(nb.volume)
    gridMoveOldChunks(g, nb)
    gridReleaseAll(g)
    g.bounds = nb
    swap(g.chunks, g.newChunks)
    g.newChunks.setLen(0)
    if not g.generate.isNil:
      gridFill(g)

proc gridClear*(g: var ChunkGridArea) {.raises: [].} =
  gridReleaseAll(g)
  g.chunks.setLen(0)
  g.bounds = Bounds()

proc chunkKeyPrefix*(key: ChunkKey): string {.raises: [].} =
  let dim = cast[uint32](int32(ord(key.id)))
  let words = [cast[uint32](key.pos.x), cast[uint32](key.pos.z), dim]
  let n = if dim != 0: 3 else: 2
  result = newString(n * 4)
  for i in 0 ..< n:
    for b in 0 ..< 4:
      result[i * 4 + b] = char((words[i] shr (8 * b)) and 0xff)
