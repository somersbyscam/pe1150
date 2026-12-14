import api
import core/util/coreutiltext

proc construct(self: DoubleTag, name: string) {.impl: "doubletag_construct".} =
  construct(Tag(self), name)

proc construct(self: DoubleTag, name: string, data: float64) {.impl: "doubletag_constructV2".} =
  construct(Tag(self), name)
  self.data = data

proc write(self: DoubleTag, output: IDataOutput) {.impl: "doubletag_write".} =
  output.writeDouble(self.data)

proc load(self: DoubleTag, input: IDataInput) {.impl: "doubletag_load".} =
  self.data = input.readDouble()

proc getId(self: DoubleTag): TagType {.impl: "doubletag_getId".} =
  tagDouble

proc toString(self: DoubleTag): string {.impl: "doubletag_toString".} =
  formatG(self.data, 6)

proc copy(self: DoubleTag): Tag {.impl: "doubletag_copy".} =
  newDoubleTag(self.getName(), self.data)

func unorderedOrEqual(a, b: float64): bool =
  zfEq(a, b) or a != a or b != b

proc equals(self: DoubleTag, other: Tag): bool {.impl: "doubletag_equals".} =
  Tag_equals(self, other) and unorderedOrEqual(self.data, DoubleTag(other).data)

proc destruct(self: DoubleTag) {.impl: "doubletag_destruct".} =
  discard
