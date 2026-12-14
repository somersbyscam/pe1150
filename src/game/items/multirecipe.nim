import api

proc isShapeless(self: MultiRecipe): bool {.impl: "multirecipe_isShapeless".} = false

proc isMultiRecipe(self: MultiRecipe): bool {.impl: "multirecipe_isMultiRecipe".} = true
