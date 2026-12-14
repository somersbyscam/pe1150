import api

proc construct(self: ZoomLayer, seedMixup: uint32, parent: Layer) {.impl: "zoomlayer_construct".} =
  construct(Layer(self), seedMixup)
  self.parent = parent

proc fillArea(self: ZoomLayer, data: var LayerData, x: int32, z: int32, width: int32, height: int32) {.impl: "zoomlayer_fillArea".} =
  let hw = ashr(width, 1)
  let hh = ashr(height, 1)
  let pw = hw + 2
  let px = ashr(x, 1)
  let pz = ashr(z, 1)
  self.parent.fillArea(data, px, pz, pw, hh + 2)
  let stride = hw * 2 + 2
  var tile {.noinit.}: array[1024, int32]
  var large: seq[int32]
  var tmp = cast[ptr UncheckedArray[int32]](addr tile[0])
  let count = int(stride) * (int(hh) * 2 + 2)
  if count > tile.len:
    large = newSeqUninit[int32](count)
    tmp = cast[ptr UncheckedArray[int32]](addr large[0])
  let front = cast[ptr UncheckedArray[int32]](data.front)
  if hh != -1 and hw > -1:
    for j in 0'i32 .. hh:
      var ul = front[j * pw]
      var dl = front[(j + 1) * pw]
      let row = int(j) * 2 * int(stride)
      for i in 0'i32 .. hw:
        self.initRandom(int64(px * 2 + i * 2), int64((j + pz) * 2))
        let ur = front[j * pw + i + 1]
        let dr = front[(j + 1) * pw + i + 1]
        let o = row + int(i) * 2
        tmp[o] = ul
        var a = [ul, dl]
        tmp[o + stride] = self.random(addr a[0], 2)
        var b = [ul, ur]
        tmp[o + 1] = self.random(addr b[0], 2)
        tmp[o + stride + 1] = self.modeOrRandom(ul, ur, dl, dr)
        dl = dr
        ul = ur
  let back = cast[ptr UncheckedArray[int32]](data.back)
  var off = int(z and 1) * int(stride)
  for j in 0 ..< int(height):
    let s = off or int(x and 1)
    if width > 0:
      copyMem(addr back[j * int(width)], addr tmp[s], int(width) * sizeof(int32))
    off += int(stride)
  data.swap()

proc zoom(T: typedesc[ZoomLayer], seedMixup: uint32, parent: Layer, count: int32): Layer {.impl: "zoomlayer_zoom".} =
  result = parent
  for i in 0 ..< count:
    result = newZoomLayer(seedMixup + 1, result)

proc destruct(self: ZoomLayer) {.impl: "zoomlayer_destruct".} =
  discard
