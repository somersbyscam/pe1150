import api
import game/worldgen/worldgentypes

proc decorate(self: TheEndBiomeDecorator, region: BlockSource, random: var Random, biome: Biome, origin: BlockPos, legacy: bool, depthScale: float32) {.impl: "theendbiomedecorator_decorate".} =
  self.decorateOres(region, random, origin)
  var rng: Random
  rng.setSeed(region.getLevel2().getSeed())
  let spikes = TheEndBiomeDecorator.loadSpikes(rng)
  for i in 0 ..< spikes.len:
    if spikes[i].startsInChunk(origin):
      let feature = newSpikeFeature(unsafeAddr spikes[i])
      discard SpikeFeature_place(feature, region, BlockPos(x: spikes[i].getCenterX(), y: 0x2d, z: spikes[i].getCenterZ()), random)

proc getSpikesForLevel(T: typedesc[TheEndBiomeDecorator], level: Level): seq[SpikeFeatureEndSpike] {.impl: "theendbiomedecorator_getSpikesForLevel".} =
  var rng: Random
  rng.setSeed(level.getSeed())
  TheEndBiomeDecorator.loadSpikes(rng)

proc loadSpikes(T: typedesc[TheEndBiomeDecorator], random: var Random): seq[SpikeFeatureEndSpike] {.impl: "theendbiomedecorator_loadSpikes".} =
  var order = [0'i32, 1, 2, 3, 4, 5, 6, 7, 8, 9]
  for i in 1 ..< 10:
    let n = cast[uint32](i + 1)
    let j = int(random.genrand_int32() mod n)
    if j != i:
      swap(order[i], order[j])
  let pi = Math.PI
  let scale = Math.mSinScale
  for i in 0'i32 ..< 10:
    let ang = (float32(i) * 0.10000000149011612'f32 * pi - pi) * (scale + scale)
    let v = order[i]
    let cx = ftoi(Math.mSin[int(cast[uint32](ftoi(ang + 16384.0'f32)) and 0xffff'u32)] * 42.0'f32)
    let cz = ftoi(Math.mSin[int(cast[uint32](ftoi(ang)) and 0xffff'u32)] * 42.0'f32)
    result.add initSpikeFeatureEndSpike(cx, cz, v div 3 + 2, v * 3 + 0x4c, cast[uint32](v - 1) < 2)

proc destruct(self: TheEndBiomeDecorator) {.impl: "theendbiomedecorator_destruct".} =
  discard
