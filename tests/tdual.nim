## Test suite for the ``dual`` module.
##
## Run with ``nimble test`` or ``make test``.

import std/[math, strutils, unittest]
import dual

const
  tol64 = 1e-9
  tol32 = 1e-4'f32

proc near[T: SomeFloat](a, b: T, tol: T): bool =
  ## Relative/absolute closeness check.
  abs(a - b) <= tol * max(T(1), max(abs(a), abs(b)))

proc near[T: SomeFloat](a, b: Dual[T], tol: T): bool =
  near(a.re, b.re, tol) and near(a.dre, b.dre, tol)

proc centralDiff[T: SomeFloat](f: proc(x: T): T, x: T): T =
  ## Numerical derivative used as an independent reference.
  let h = when T is float64: 1e-6 else: 1e-2'f32
  (f(x + h) - f(x - h)) / (2 * h)

template checkFunction(fn: untyped, x0: float64) =
  ## The dual version of ``fn`` must match the real version for the value
  ## and a finite-difference estimate for the derivative.
  block:
    let d = fn(dual(x0))
    check near(d.re, fn(x0), tol64)
    check near(d.dre, centralDiff(proc(x: float64): float64 = fn(x), x0), 1e-6)

suite "construction":
  test "default derivative is 1":
    let x = dual(2.5)
    check x.re == 2.5
    check x.dre == 1.0

  test "explicit derivative":
    let x = dual(2.5, -3.0)
    check x.re == 2.5
    check x.dre == -3.0

  test "dual64 and dual32 constructors":
    let a = dual64(1.5)
    let b = dual32(1.5)
    check a is Dual64
    check b is Dual32
    check a == dual(1.5, 1.0)
    check b == dual(1.5'f32, 1.0'f32)

  test "generic constructor infers precision":
    check dual(1.0'f32) is Dual32
    check dual(1.0) is Dual64

  test "string representation":
    check $dual(1.0, 2.0) == "(1.0, 2.0)"

suite "equality":
  test "reflexive":
    let a = dual(1.0, 2.0)
    check a == a

  test "different real or dual part":
    check dual(1.0, 2.0) != dual(1.0, 3.0)
    check dual(1.0, 2.0) != dual(0.0, 2.0)

suite "arithmetic":
  setup:
    let
      a = dual(1.0, 2.0)
      b = dual(-1.0, -2.0)
      z = dual(0.0, 0.0)

  test "addition":
    check a + b == z
    check a + 3.0 == dual(4.0, 2.0)
    check 3.0 + a == dual(4.0, 2.0)

  test "subtraction":
    check a - a == z
    check a - b == dual(2.0, 4.0)
    check a - 3.0 == dual(-2.0, 2.0)
    check 3.0 - a == dual(2.0, -2.0)

  test "unary minus":
    check -a == b

  test "multiplication":
    check a * b == dual(-1.0, -4.0)
    check a * 3.0 == dual(3.0, 6.0)
    check 3.0 * a == dual(3.0, 6.0)

  test "division":
    check a / b == dual(-1.0, 0.0)
    check a / 1.0 == dual(1.0, 2.0)
    check a / 2.0 == dual(0.5, 1.0)
    check 2.0 / a == dual(2.0, -4.0)

  test "division is the inverse of multiplication":
    let c = dual(3.0, 0.5)
    check near((a * c) / c, a, tol64)

  test "reciprocal":
    check inv(dual(2.0, 1.0)) == dual(0.5, -0.25)
    check near(dual(4.0, 3.0) * inv(dual(4.0, 3.0)), dual(1.0, 0.0), tol64)

suite "in-place operators":
  setup:
    let
      a = dual(1.5, 2.0)
      b = dual(-0.5, 3.0)

  test "+=":
    var c = a
    c += b
    check c == a + b

  test "-=":
    var c = a
    c -= b
    check c == a - b

  test "*=":
    var c = a
    c *= b
    check c == a * b

  test "/=":
    var c = a
    c /= b
    check c == a / b

  test "with a real right-hand side":
    var c = a
    c += 2.0
    check c == a + 2.0
    c = a
    c -= 2.0
    check c == a - 2.0
    c = a
    c *= 2.0
    check c == a * 2.0
    c = a
    c /= 2.0
    check c == a / 2.0
    var d = dual32(1.5, 2.0)
    d *= 2.0'f32
    check d == dual32(3.0, 4.0)

suite "elementary functions":
  test "value and derivative agree with finite differences":
    for x0 in [0.3, 0.75, 1.75, 2.5]:
      checkFunction(sqrt, x0)
      checkFunction(exp, x0)
      checkFunction(ln, x0)
      checkFunction(sin, x0)
      checkFunction(cos, x0)
      checkFunction(tan, x0)
      checkFunction(arctan, x0)
      checkFunction(sinh, x0)
      checkFunction(cosh, x0)
      checkFunction(tanh, x0)

  test "inverse trig on (-1, 1)":
    for x0 in [-0.8, -0.2, 0.0, 0.4, 0.9]:
      checkFunction(arcsin, x0)
      checkFunction(arccos, x0)

  test "closed-form derivatives":
    let a = dual(1.0, 2.0)
    check near(exp(a), dual(exp(1.0), 2.0 * exp(1.0)), tol64)
    check near(ln(a), dual(0.0, 2.0), tol64)
    check near(sin(a), dual(sin(1.0), 2.0 * cos(1.0)), tol64)
    check near(cos(a), dual(cos(1.0), -2.0 * sin(1.0)), tol64)

  test "derivative seed scales the result":
    let x = dual(0.7, 3.0)
    check near(sin(x).dre, 3.0 * cos(0.7), tol64)

suite "powers":
  setup:
    let x = dual(1.75)

  test "real exponent":
    check near(pow(x, 3.0), dual(pow(1.75, 3.0), 3.0 * pow(1.75, 2.0)), tol64)
    check near(pow(x, -1.0), inv(x), tol64)

  test "dual exponent x^x":
    check near(pow(x, x), dual(pow(1.75, 1.75), pow(1.75, 1.75) * (ln(1.75) + 1.0)), tol64)

  test "constant dual exponent matches real exponent":
    check near(pow(x, dual(2.5, 0.0)), pow(x, 2.5), tol64)

  test "constant base, variable exponent: d/dy 2^y":
    let y = dual(3.0)
    check near(pow(dual(2.0, 0.0), y), dual(8.0, 8.0 * ln(2.0)), tol64)

  test "sqrt is pow 0.5":
    check near(sqrt(x), dual(sqrt(1.75), 0.5 / sqrt(1.75)), tol64)

suite "composite expressions":
  test "chain and quotient rules":
    let
      x = dual(1.75)
      r = x.re
      f = (sin(x) * exp(x) - x) / pow(x, 2.0)
      fr = (sin(r) * exp(r) - r) / pow(r, 2.0)
      dfr = ((cos(r) * exp(r) + sin(r) * exp(r) - 1.0) * pow(r, 2.0) -
             2.0 * r * (sin(r) * exp(r) - r)) / pow(r, 4.0)
    check near(f, dual(fr, dfr), tol64)

  test "nested functions":
    let
      x = dual(0.6)
      f = ln(cosh(sin(x)))
    check near(f.dre, tanh(sin(0.6)) * cos(0.6), tol64)

suite "root finding":
  test "float64: root of sin near 3 is pi":
    check near(root(dual(3.0), sin), PI, 1e-8)

  test "float64: user-supplied function":
    proc f(x: Dual64): Dual64 = x * x - 2.0
    check near(root(dual(1.0), f), sqrt(2.0), 1e-8)

  test "float32: root of sin near 3 is pi":
    check near(root(dual32(3.0), sin), PI.float32, tol32)

  test "default cap is 30 iterations":
    var calls = 0
    proc noRoot(x: Dual64): Dual64 =
      inc calls
      x * x + 1.0
    expect RootNotFoundError:
      discard root(dual(0.5), noRoot)
    check calls == 30

  test "custom cap":
    var calls = 0
    proc noRoot(x: Dual64): Dual64 =
      inc calls
      x * x + 1.0
    expect RootNotFoundError:
      discard root(dual(0.5), noRoot, maxIter = 5)
    check calls == 5

  test "error message reports the cap and where it started and stopped":
    proc noRoot(x: Dual64): Dual64 = x * x + 1.0
    var msg = ""
    try:
      discard root(dual(0.5), noRoot, maxIter = 7)
    except RootNotFoundError:
      msg = getCurrentExceptionMsg()
    check "in 7 iterations" in msg
    check "started at 0.5" in msg
    check "stopped at " in msg

  test "divergent iteration raises":
    # Newton's method on arctan diverges when started far enough from 0.
    expect RootNotFoundError:
      discard root(dual(2.0), arctan)

  test "zero derivative raises instead of looping":
    proc flat(x: Dual64): Dual64 = x * 0.0 + 1.0
    expect RootNotFoundError:
      discard root(dual(1.0), flat)

  test "starting exactly on a root with zero slope returns that root":
    proc sq(x: Dual64): Dual64 = x * x
    proc cube(x: Dual64): Dual64 = x * x * x
    check root(dual(0.0), sq) == 0.0
    check root(dual(0.0), cube) == 0.0
    check root(dual32(0.0), proc(x: Dual32): Dual32 = x * x) == 0'f32

  test "repeated roots converge, with the documented loss of accuracy":
    proc sq(x: Dual64): Dual64 = x * x
    proc cube(x: Dual64): Dual64 = x * x * x
    check abs(root(dual(1.0), sq)) < 1e-4
    check abs(root(dual(1.0), cube)) < 1e-2

  test "converges quickly when started near a root":
    var calls = 0
    proc f(x: Dual64): Dual64 =
      inc calls
      x * x - 2.0
    check near(root(dual(1.0), f), sqrt(2.0), 1e-8)
    check calls <= 10

suite "single precision":
  test "arithmetic and functions on Dual32":
    let
      a = dual32(1.0, 2.0)
      b = dual32(-1.0, -2.0)
    check a + b == dual32(0.0, 0.0)
    check a * b == dual32(-1.0, -4.0)
    check a / 2.0'f32 == dual32(0.5, 1.0)
    check near(exp(a), dual32(exp(1.0'f32), 2.0'f32 * exp(1.0'f32)), tol32)
    check near(sin(a).dre, 2.0'f32 * cos(1.0'f32), tol32)

# ---------------------------------------------------------------------------
# Coverage of the rest of std/math
# ---------------------------------------------------------------------------

template checkBinary(fn: untyped, x0, y0: float64) =
  ## Checks both partial derivatives of a binary function against finite
  ## differences, and that the mixed real/dual overloads agree.
  block:
    let
      dx = fn(dual(x0), dual(y0, 0.0))
      dy = fn(dual(x0, 0.0), dual(y0))
    check near(dx.re, fn(x0, y0), tol64)
    check near(dx.dre, centralDiff(proc(t: float64): float64 = fn(t, y0), x0), 1e-6)
    check near(dy.dre, centralDiff(proc(t: float64): float64 = fn(x0, t), y0), 1e-6)
    check fn(dual(x0), y0) == dx
    check fn(x0, dual(y0)) == dy

suite "more elementary functions":
  test "roots and logarithms":
    for x0 in [0.3, 1.75, 8.0]:
      checkFunction(cbrt, x0)
      checkFunction(log10, x0)
      checkFunction(log2, x0)
    checkFunction(cbrt, -2.0)

  test "log with arbitrary base":
    checkBinary(log, 5.0, 3.0)
    checkBinary(log, 0.4, 10.0)

  test "inverse hyperbolic functions":
    for x0 in [-1.5, 0.2, 2.0]:
      checkFunction(arcsinh, x0)
    for x0 in [1.2, 3.0]:
      checkFunction(arccosh, x0)
      checkFunction(arccoth, x0)
      checkFunction(arcsec, x0)
      checkFunction(arccsc, x0)
    for x0 in [-0.5, 0.4]:
      checkFunction(arctanh, x0)
      checkFunction(arcsech, abs(x0))

  test "reciprocal trig and hyperbolic functions":
    for x0 in [-1.2, 0.4, 2.0]:
      checkFunction(cot, x0)
      checkFunction(sec, x0)
      checkFunction(csc, x0)
      checkFunction(coth, x0)
      checkFunction(sech, x0)
      checkFunction(csch, x0)
      checkFunction(arccot, x0)
      checkFunction(arccsch, x0)

  test "arctan2 in every quadrant":
    for (y0, x0) in [(1.0, 2.0), (1.0, -2.0), (-1.0, -2.0), (-1.0, 2.0)]:
      checkBinary(arctan2, y0, x0)

  test "hypot":
    checkBinary(hypot, 3.0, 4.0)
    checkBinary(hypot, -1.5, 0.5)

  test "degrees and radians":
    check near(degToRad(dual(180.0)), dual(PI, PI / 180), tol64)
    check near(radToDeg(dual(PI)), dual(180.0, 180 / PI), tol64)
    check near(radToDeg(degToRad(dual(37.0, 2.0))), dual(37.0, 2.0), tol64)

suite "powers (extended)":
  test "integer power operator":
    let x = dual(1.5, 2.0)
    check near(x ^ 3, x * x * x, tol64)
    check x ^ 1 == x
    check x ^ 0 == dual(1.0, 0.0)
    check near(dual(0.0) ^ 2, dual(0.0, 0.0), tol64)

  test "float power operators":
    let x = dual(1.5)
    check x ^ 2.5 == pow(x, 2.5)
    check 2.0 ^ x == pow(2.0, x)
    check x ^ x == pow(x, x)

  test "real base, dual exponent":
    check near(pow(2.0, dual(3.0)), dual(8.0, 8.0 * ln(2.0)), tol64)

  test "zero exponent gives a zero derivative, even at zero":
    for x0 in [0.0, 2.0, -3.0]:
      check pow(dual(x0), 0.0) == dual(1.0, 0.0)
      check pow(dual(x0), dual(0.0, 0.0)) == dual(1.0, 0.0)
      check dual(x0) ^ 0.0 == dual(1.0, 0.0)
      check dual(x0) ^ 0 == dual(1.0, 0.0)

  test "zero base with positive exponent":
    check pow(dual(0.0), 2.0) == dual(0.0, 0.0)
    check pow(dual(0.0), 1.0) == dual(0.0, 1.0)

  test "varying exponent at zero still uses the ln term":
    # d/dy 2^y at y = 0 is ln 2.
    check near(pow(dual(2.0, 0.0), dual(0.0)), dual(1.0, ln(2.0)), tol64)

  test "negative base with constant exponent has a finite derivative":
    let r = pow(dual(-2.0), dual(2.0, 0.0))
    check near(r, dual(4.0, -4.0), tol64)
    check not isNaN(r)

suite "special functions":
  test "digamma":
    const eulerGamma = 0.57721566490153286
    check near(digamma(1.0), -eulerGamma, 1e-14)
    check near(digamma(0.5), -eulerGamma - 2 * ln(2.0), 1e-14)
    check near(digamma(10.0), 2.251752589066721, 1e-14)
    check near(digamma(-0.5), 0.03648997397857652, 1e-14)
    check isNaN(digamma(0.0))
    check isNaN(digamma(-3.0))
    check near(digamma(2.5'f32), digamma(2.5).float32, tol32)

  test "digamma is the derivative of lgamma":
    for x0 in [0.3, 1.0, 2.5, 7.0, 15.0]:
      check near(digamma(x0), centralDiff(proc(t: float64): float64 = lgamma(t), x0), 1e-6)

  test "error functions":
    for x0 in [-1.0, 0.0, 0.5, 2.0]:
      checkFunction(erf, x0)
      checkFunction(erfc, x0)

  test "gamma functions":
    for x0 in [0.4, 1.0, 2.5, 4.5, -0.5, -2.5]:
      checkFunction(gamma, x0)
      checkFunction(lgamma, x0)
    check near(gamma(dual(5.0)).re, 24.0, tol64)

suite "sign, comparison and classification":
  test "comparisons use the real part":
    check dual(1.0, 5.0) < dual(2.0, 0.0)
    check dual(1.0, 5.0) <= dual(1.0, 0.0)
    check not (dual(2.0) < dual(1.0))
    check dual(1.0) < 2.0
    check 0.5 < dual(1.0)
    check dual(1.0) <= 1.0
    check 1.0 <= dual(1.0)
    check dual(3.0) > dual(2.0)

  test "min, max and clamp":
    let
      a = dual(1.0, 3.0)
      b = dual(2.0, -1.0)
    check min(a, b) == a
    check max(a, b) == b
    check clamp(dual(5.0, 2.0), dual(0.0, 0.0) .. dual(1.0, 0.0)) == dual(1.0, 0.0)
    check clamp(dual(0.5, 2.0), dual(0.0, 0.0) .. dual(1.0, 0.0)) == dual(0.5, 2.0)

  test "abs":
    check abs(dual(-2.0, 3.0)) == dual(2.0, -3.0)
    check abs(dual(2.0, 3.0)) == dual(2.0, 3.0)
    checkFunction(abs, -1.5)
    checkFunction(abs, 1.5)

  test "copySign":
    check copySign(dual(2.0, 3.0), dual(-1.0)) == dual(-2.0, -3.0)
    check copySign(dual(-2.0, 3.0), 1.0) == dual(2.0, -3.0)
    check copySign(dual(2.0, 3.0), 1.0) == dual(2.0, 3.0)
    check copySign(5.0, dual(-1.0)) == dual(-5.0, 0.0)

  test "sign and classification":
    check sgn(dual(-2.0)) == -1
    check sgn(dual(0.0)) == 0
    check sgn(dual(3.0)) == 1
    check signbit(dual(-0.0))
    check not signbit(dual(1.0))
    check isNaN(dual(NaN))
    check isNaN(dual(1.0, NaN))
    check not isNaN(dual(1.0))
    check classify(dual(1.0)) == fcNormal
    check classify(dual(Inf)) == fcInf
    check classify(dual(0.0)) == fcZero

  test "almostEqual":
    check almostEqual(dual(0.1 + 0.2, 1.0), dual(0.3, 1.0))
    check not almostEqual(dual(0.3, 1.0), dual(0.3, 1.1))

suite "rounding and remainders":
  test "rounding functions are piecewise constant":
    let x = dual(2.7, 5.0)
    check floor(x) == dual(2.0, 0.0)
    check ceil(x) == dual(3.0, 0.0)
    check trunc(dual(-2.7, 5.0)) == dual(-2.0, 0.0)
    check round(x) == dual(3.0, 0.0)
    check near(round(dual(2.345, 5.0), 2), dual(2.35, 0.0), tol64)

  test "mod (sign of the dividend)":
    checkBinary(`mod`, 7.3, 2.0)
    checkBinary(`mod`, -7.3, 2.0)
    checkBinary(`mod`, 7.3, -2.0)

  test "floorMod (sign of the divisor)":
    checkBinary(floorMod, 7.3, 2.0)
    checkBinary(floorMod, -7.3, 2.0)
    checkBinary(floorMod, 7.3, -2.0)

  test "euclMod (never negative)":
    checkBinary(euclMod, 7.3, 2.0)
    checkBinary(euclMod, -7.3, 2.0)
    checkBinary(euclMod, -7.3, -2.0)
    check euclMod(dual(-7.3), -2.0).re >= 0

  test "splitDecimal":
    let (ip, fp) = splitDecimal(dual(3.25, 2.0))
    check ip == dual(3.0, 0.0)
    check near(fp, dual(0.25, 2.0), tol64)

  test "frexp":
    let (f, e) = frexp(dual(12.0, 3.0))
    check e == 4
    check f == dual(0.75, 3.0 / 16)
    var e2: int
    check frexp(dual(12.0, 3.0), e2) == f
    check e2 == 4

suite "sequence functions":
  setup:
    let xs = [dual(1.0, 1.0), dual(2.0, 0.5), dual(3.0, -1.0)]

  test "sum and prod":
    check sum(xs) == xs[0] + xs[1] + xs[2]
    check prod(xs) == xs[0] * xs[1] * xs[2]
    check prod(newSeq[Dual64]()) == dual(1.0, 0.0)

  test "cumulative sums and products":
    check cumsummed(xs) == @[xs[0], xs[0] + xs[1], xs[0] + xs[1] + xs[2]]
    check cumproded(xs) == @[xs[0], xs[0] * xs[1], xs[0] * xs[1] * xs[2]]
    var a = xs
    cumsum(a)
    check a == cumsummed(xs)
    var b = xs
    cumprod(b)
    check b == cumproded(xs)

suite "integer arguments":
  setup:
    let x = dual(1.5, 2.0)

  test "integer on either side of arithmetic":
    check 2 + x == 2.0 + x
    check 2 - x == 2.0 - x
    check 2 * x == 2.0 * x
    check 2 / x == 2.0 / x
    check x + 2 == x + 2.0
    check x * 2 == x * 2.0
    let n = 3
    check n * x == 3.0 * x
    check 2 * dual32(1.5, 2.0) == dual32(3.0, 4.0)

  test "integer comparisons":
    check 1 < x
    check 1 <= x
    check x < 2
    check 2 > x
    check not (2 < x)

  test "integer first argument of binary functions":
    check arctan2(2, x) == arctan2(2.0, x)
    check hypot(2, x) == hypot(2.0, x)
    check log(2, x) == log(2.0, x)
    check 7 mod x == 7.0 mod x
    check floorMod(7, x) == floorMod(7.0, x)
    check euclMod(7, x) == euclMod(7.0, x)
    check copySign(2, x) == copySign(2.0, x)
    check pow(2, x) == pow(2.0, x)
    check 2 ^ x == 2.0 ^ x
    check pow(2, dual32(1.5)) == pow(2'f32, dual32(1.5))

suite "single precision (extended)":
  test "new functions on Dual32":
    let x = dual32(0.6)
    check near(cbrt(x).dre, 1'f32 / (3'f32 * cbrt(0.6'f32) ^ 2), tol32)
    check near(arctanh(x).dre, 1'f32 / (1'f32 - 0.36'f32), tol32)
    check near(gamma(x).dre, gamma(0.6'f32) * digamma(0.6'f32), tol32)
    check near(erf(x).dre, 2'f32 / sqrt(PI.float32) * exp(-0.36'f32), tol32)
    check near(hypot(x, 0.8'f32), dual32(1.0, 0.6), tol32)
    check x ^ 2 == x * x

suite "unseeded arguments contribute exactly zero":
  # A dual number with derivative part 0 is a constant. At a point where a
  # function is singular (an infinite or NaN derivative), it must still add
  # nothing to the derivative of the whole expression rather than turning it
  # into NaN through 0 * inf. This is what makes a gradient by one seeded
  # variable at a time correct when another input sits on a singular point.
  setup:
    let x = dual(2.0)                 # the variable we differentiate by

  test "one-argument functions at their singular points":
    let c0 = dual(0.0, 0.0)
    let c1 = dual(1.0, 0.0)
    let cm1 = dual(-1.0, 0.0)
    # (Only functions whose value stays finite there: an infinite value,
    # as of inv(0), makes x * value NaN in any arithmetic.)
    for f in [x * sqrt(c0), x * cbrt(c0), x * arcsin(c1), x * arccos(cm1),
              x * arccosh(c1), x * pow(c0, 0.5), x * (c0 ^ 0.5),
              x * pow(c0, dual(0.5, 0.0)), x * hypot(c0, c0),
              x * arctan2(c0, c0),
              sqrt(c0) + x, ln(c0) * 0.0 + x * 0.0]:
      check not isNaN(f.dre)

  test "derivatives are exact, not just finite":
    check (x * sqrt(dual(0.0, 0.0))).dre == 0.0
    check (x + sqrt(dual(0.0, 0.0))).dre == 1.0
    check (x * cbrt(dual(0.0, 0.0)) + x * x).dre == 4.0
    check (x * arcsin(dual(1.0, 0.0))).dre == PI / 2
    check (sqrt(dual(0.0, 0.0)) + ln(x)).dre == 0.5
    check (x * hypot(dual(0.0, 0.0), dual(0.0, 0.0))).dre == 0.0
    check (x / dual(4.0, 0.0)).dre == 0.25

  test "division by an unseeded zero":
    # 1/0 is infinite; its derivative part must not be NaN when unseeded.
    check (1.0 / dual(0.0, 0.0)).dre == 0.0
    check inv(dual(0.0, 0.0)) == dual(Inf, 0.0)

  test "a constant base of zero with a varying exponent":
    # 0^y is identically 0 for y > 0, so its derivative in y is 0, not NaN.
    for y0 in [0.5, 1.0, 2.0, 3.5]:
      check pow(0.0, dual(y0)) == dual(0.0, 0.0)
      check 0.0 ^ dual(y0) == dual(0.0, 0.0)
      check pow(0, dual(y0)) == dual(0.0, 0.0)
      check pow(dual(0.0, 0.0), dual(y0)) == dual(0.0, 0.0)
    check pow(0'f32, dual32(2.0)) == dual32(0, 0)

  test "zero base, varying base: d/dx x^b at 0":
    check pow(dual(0.0), dual(3.0, 0.0)) == dual(0.0, 0.0)
    check pow(dual(0.0), dual(1.0, 0.0)) == dual(0.0, 1.0)

  test "a seeded argument at a singular point still gives inf, as it should":
    check (sqrt(dual(0.0))).dre == Inf
    check classify((ln(dual(0.0))).dre) == fcInf

  test "pow fast and slow paths agree":
    for a in [0.3, 1.0, 2.5, 40.0]:
      for y in [-1.5, 0.5, 1.0, 2.0, 3.7]:
        check near(pow(dual(a), y), dual(pow(a, y), y * pow(a, y - 1)), 1e-14)

  test "pow when a^y overflows or underflows":
    let big = pow(dual(1e200), 2.0)
    check big.re == Inf
    check near(big.dre, 2e200, tol64)
    let tiny = pow(dual(1e-200), 2.0)
    check tiny.re == 0.0
    check near(tiny.dre, 2e-200, tol64)

# unittest keeps its console formatter in a global that is never freed; drop it
# so valgrind sees a clean exit.
resetOutputFormatters()
