from api import ServerPlayerQueuedChunk
from game/entity/chunkorder import RankedChunk
from game/entity/nearby import NearbyPlayers

var
  chunkOrderBuffer* {.threadvar.}: seq[RankedChunk[ServerPlayerQueuedChunk]]
  nearbyBuffer* {.threadvar.}: NearbyPlayers
  zlibBuffer {.threadvar.}: seq[uint8]

proc takeZlibBuffer*(size: int): seq[uint8] =
  if zlibBuffer.len >= size:
    return move(zlibBuffer)
  newSeqUninit[uint8](size)

proc returnZlibBuffer*(buffer: sink seq[uint8]) =
  if buffer.len > zlibBuffer.len:
    zlibBuffer = buffer

proc releaseWorkBuffers*() =
  reset(chunkOrderBuffer)
  reset(nearbyBuffer)
  reset(zlibBuffer)
