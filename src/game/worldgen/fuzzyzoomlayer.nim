import api

proc construct(self: FuzzyZoomLayer, seedMixup: uint32, parent: Layer) {.impl: "fuzzyzoomlayer_construct".} =
  construct(ZoomLayer(self), seedMixup, parent)

proc zoom(T: typedesc[FuzzyZoomLayer], seedMixup: uint32, parent: Layer, count: int32): Layer {.impl: "fuzzyzoomlayer_zoom".} =
  result = parent
  var s = seedMixup
  for i in 0 ..< count:
    result = newFuzzyZoomLayer(s, result)
    inc s

proc modeOrRandom(self: FuzzyZoomLayer, a: int32, b: int32, c: int32, d: int32): int32 {.impl: "fuzzyzoomlayer_modeOrRandom".} =
  var vals = [a, b, c, d]
  self.random(addr vals[0], 4)

proc destruct(self: FuzzyZoomLayer) {.impl: "fuzzyzoomlayer_destruct".} =
  discard
