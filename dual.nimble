# Package

version       = "0.3.0"
author        = "Jason Nielsen"
description   = "Implementation of dual numbers"
license       = "MIT"


# Dependencies

requires "nim >= 2.0.0"

# Tests
task test, "Runs the test suite.":
  exec "nim c -r --hints:off tests/tdual.nim"
