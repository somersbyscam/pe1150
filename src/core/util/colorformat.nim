import api

proc codeSlot(i: int): ptr string =
  case i
  of 0: addr ColorFormat.BLACK
  of 1: addr ColorFormat.DARK_BLUE
  of 2: addr ColorFormat.DARK_GREEN
  of 3: addr ColorFormat.DARK_AQUA
  of 4: addr ColorFormat.DARK_RED
  of 5: addr ColorFormat.DARK_PURPLE
  of 6: addr ColorFormat.GOLD
  of 7: addr ColorFormat.GRAY
  of 8: addr ColorFormat.DARK_GRAY
  of 9: addr ColorFormat.BLUE
  of 10: addr ColorFormat.GREEN
  of 11: addr ColorFormat.AQUA
  of 12: addr ColorFormat.RED
  of 13: addr ColorFormat.LIGHT_PURPLE
  of 14: addr ColorFormat.YELLOW
  else: addr ColorFormat.WHITE

proc FromString(T: typedesc[ColorFormat], name: string): ptr string {.impl: "colorformat_FromString".} =
  case Util.toLower(name)
  of "escape": addr ColorFormat.ESCAPE
  of "black": codeSlot(0)
  of "dark_blue": codeSlot(1)
  of "dark_green": codeSlot(2)
  of "dark_aqua": codeSlot(3)
  of "dark_red": codeSlot(4)
  of "dark_purple": codeSlot(5)
  of "gold": codeSlot(6)
  of "gray": codeSlot(7)
  of "dark_gray": codeSlot(8)
  of "blue": codeSlot(9)
  of "green": codeSlot(10)
  of "aqua": codeSlot(11)
  of "red": codeSlot(12)
  of "light_purple": codeSlot(13)
  of "yellow": codeSlot(14)
  of "white": codeSlot(15)
  of "obfuscated": addr ColorFormat.OBFUSCATED
  of "bold": addr ColorFormat.BOLD
  of "italic": addr ColorFormat.ITALIC
  of "reset": addr ColorFormat.RESET
  else: nil

proc ColorFromChar(T: typedesc[ColorFormat], c: char): ptr Color {.impl: "colorformat_ColorFromChar".} =
  var code = ColorFormat.ESCAPE
  code.add c
  ColorFormat.ColorFromColorCode(code)

proc ColorFromColorCode(T: typedesc[ColorFormat], code: string): ptr Color {.impl: "colorformat_ColorFromColorCode".} =
  for i in 0 ..< 16:
    if codeSlot(i)[] == code:
      return addr ColorFormat.COLORS[i]
  nil

proc IsColorCode(T: typedesc[ColorFormat], c: char): bool {.impl: "colorformat_IsColorCode".} =
  c in {'0' .. '9'} or c in {'a' .. 'f'}

proc ColorCodeFromColor(T: typedesc[ColorFormat], color: Color): string {.impl: "colorformat_ColorCodeFromColor".} =
  let argb = color.toARGB()
  for i in 0 ..< 16:
    if ColorFormat.COLORS[i].toARGB() == argb:
      return codeSlot(i)[]
  Util.EMPTY_STRING
