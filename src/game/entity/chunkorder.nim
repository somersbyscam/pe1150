from primitives import stdSort

type RankedChunk*[T] = object
  chunk: T
  distance: float32

proc orderChunks*[T](queue: var seq[T], scratch: var seq[RankedChunk[T]], x, z: float32) =
  if queue.len < 2: return
  scratch.setLen(queue.len)
  for i, chunk in queue:
    let dx = float32((chunk.pos.x shl 4) or 8) - x
    let dz = float32((chunk.pos.z shl 4) or 8) - z
    scratch[i] = RankedChunk[T](chunk: chunk, distance: dz * dz + dx * dx)
  stdSort(scratch, proc(a, b: RankedChunk[T]): bool = not (a.distance >= b.distance))
  for i, ranked in scratch: queue[i] = ranked.chunk
