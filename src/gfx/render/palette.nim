import api

proc getColor(T: typedesc[Palette], color: PaletteColor): Color {.impl: "palette_getColor".} =
  let table = [Palette.WHITE, Palette.ORANGE, Palette.MAGENTA, Palette.LIGHT_BLUE, Palette.YELLOW, Palette.LIGHT_GREEN, Palette.PINK, Palette.GRAY, Palette.SILVER, Palette.CYAN, Palette.PURPLE, Palette.BLUE, Palette.BROWN, Palette.GREEN, Palette.RED, Palette.BLACK]
  table[ord(color) and 15]

proc getColorString(T: typedesc[Palette], color: PaletteColor): string {.impl: "palette_getColorString".} =
  const names = ["white", "orange", "magenta", "light_blue", "yellow", "lime", "pink", "gray", "silver", "cyan",
    "purple", "blue", "brown", "green", "red", "black"]
  names[ord(color) and 15]

proc fromByte(T: typedesc[Palette], value: uint8): PaletteColor {.impl: "palette_fromByte".} =
  cast[PaletteColor](value)
