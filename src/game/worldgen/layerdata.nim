import api

proc swap(self: var LayerData) {.impl: "layerdata_swap".} =
  swap(self.front, self.back)
