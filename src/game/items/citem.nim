import api

proc construct(self: CItem, inst: ItemInstance, recipe: Recipe, text: string) {.impl: "citem_construct".} =
  construct(self.inst, inst)
  self.recipe = recipe
  self.text = text
  self.sortText = text
  self.unk38 = 30000
  self.unk3c = 0
  self.reqItems = @[]
  self.unk4c = false

proc destruct(self: CItem) {.impl: "citem_destruct".} =
  destruct(self.inst)
