import api

proc getRectangles(T: typedesc[MinimumCoveringRectangles], mask: var seq[uint8], width: uint32, height: uint32): seq[Rect2D] {.impl: "minimumcoveringrectangles_getRectangles".} =
  var bestX, bestY, bestW, bestH: uint32
  var ty = 0'u32
  while true:
    let y0 = ty * 16'u32
    let yEnd = if height <= y0 + 16'u32: height else: y0 + 16'u32
    var tx = 0'u32
    while true:
      let x0 = tx * 16'u32
      let xEnd = if width <= x0 + 16'u32: width else: x0 + 16'u32
      if x0 != xEnd:
        while y0 != yEnd:
          var bestArea = 0'u32
          var x = x0
          while true:
            if x - 1'u32 != xEnd:
              var y = y0
              while true:
                var x2 = xEnd
                if y - 1'u32 != yEnd:
                  while true:
                    let w = x2 - x
                    var y2 = yEnd
                    if w == 0:
                      block emptyWidth:
                        while true:
                          let h = y2 - y
                          if bestArea != 0:
                            break emptyWidth
                          y2 = y2 - 1'u32
                          bestArea = 0
                          bestH = h
                          bestW = w
                          bestX = x
                          bestY = y
                          if y2 == y - 1'u32:
                            break
                        bestArea = 0
                    else:
                      while true:
                        let area = (y2 - y) * w
                        if area < bestArea:
                          break
                        var filled = true
                        if y2 != y:
                          var cx = x
                          while filled:
                            var cy = y
                            while true:
                              if mask[int(cx * height + cy)] == 0:
                                filled = false
                                break
                              cy = cy + 1'u32
                              if cy == y2:
                                break
                            if not filled:
                              break
                            cx = cx + 1'u32
                            if cx == x2:
                              break
                        if filled:
                          bestW = w
                          bestX = x
                          bestY = y
                          bestH = y2 - y
                          bestArea = area
                        y2 = y2 - 1'u32
                        if y2 == y - 1'u32:
                          break
                    x2 = x2 - 1'u32
                    if x2 == x - 1'u32:
                      break
                y = y + 1'u32
                if y == yEnd:
                  break
            x = x + 1'u32
            if x == xEnd:
              break
          if bestArea == 0:
            break
          result.add Rect2D(x: cast[int32](bestX), y: cast[int32](bestY), width: cast[int32](bestW),
            height: cast[int32](bestH), unk10: 0, unk14: 0)
          if bestW != 0 and bestH != 0:
            var cx = bestX
            while true:
              var index = height * cx + bestY
              var left = bestH
              while true:
                mask[int(index)] = 0
                index = index + 1'u32
                left = left - 1'u32
                if left == 0:
                  break
              cx = cx + 1'u32
              if cx == bestW + bestX:
                break
      let more = tx != (width - 1'u32) shr 4
      tx = tx + 1'u32
      if not more:
        break
    let last = ty == (height - 1'u32) shr 4
    ty = ty + 1'u32
    if last:
      break
