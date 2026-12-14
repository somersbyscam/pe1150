const here = currentSourcePath()

proc vendorDir*(name: string): string {.compileTime.} =
  var path = here
  for step in 0 ..< 2:
    var cut = path.len - 1
    while cut >= 0 and path[cut] notin {'/', '\\'}:
      dec cut
    path = path.substr(0, cut - 1)
  path & "/vendor/" & name
