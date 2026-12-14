import api

proc construct(self: var PixelCalc, pixelsPerMillimeter: float32) {.impl: "pixelcalc_construct".} =
  self.pixelsPerMillimeter = pixelsPerMillimeter
  self.millimetersPerPixel = 1'f32 / pixelsPerMillimeter

proc setPixelsPerMillimeter(self: var PixelCalc, pixelsPerMillimeter: float32) {.impl: "pixelcalc_setPixelsPerMillimeter".} =
  self.pixelsPerMillimeter = pixelsPerMillimeter
  self.millimetersPerPixel = 1'f32 / pixelsPerMillimeter

proc millimetersToPixels(self: PixelCalc, mm: float32): float32 {.impl: "pixelcalc_millimetersToPixels".} =
  self.pixelsPerMillimeter * mm

proc pixelsToMillimeters(self: PixelCalc, pixels: float32): float32 {.impl: "pixelcalc_pixelsToMillimeters".} =
  self.millimetersPerPixel * pixels
