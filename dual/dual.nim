## This module implements dual numbers.

import std/[fenv, math]

type
  Dual*[T: SomeFloat] = object
    re*, dre*: T
  # Special cases for double and single floating point
  Dual64* = Dual[float64]
  Dual32* = Dual[float32]

proc dual*[T: SomeFloat](re: T, dre: T = 1.0): Dual[T] =
  ## Create a dual number.
  result.re = re
  result.dre = dre

proc dual32*(re: float32, dre: float32 = 1.0): Dual[float32] =
  ## Create dual number (32 bit IEEE single precision float).
  result.re = re
  result.dre = dre

proc dual64*(re: float64, dre: float64 = 1.0): Dual[float64] =
  ## Create a dual number (64 bit IEEE double precision float).
  result.re = re
  result.dre = dre

# ---------------------------------------------------------------------------
# Chain rule
#
# Every function below is defined by its value and derivative at ``x.re``;
# these two procs propagate them. An unseeded (zero) derivative part
# contributes exactly zero, so a constant argument never turns into NaN
# through ``inf * 0`` (for example ``sqrt`` of a constant 0 while
# differentiating with respect to another variable).
#
# Only an infinite or NaN derivative can break that (a finite one times zero
# is already zero), so each proc checks once that its derivatives are finite
# and then multiplies plainly; the per-term zero checks run only otherwise.
#
# The formulas are those of the ``hyperdual`` package, so a dual number's
# ``dre`` equals the ``e1`` part of the same computation on hyper-dual
# numbers.
# ---------------------------------------------------------------------------

proc term[T](f, m: T): T {.inline.} =
  ## ``f * m``, but exactly zero when ``m`` is zero.
  if m == 0: T(0) else: f * m

proc finite[T](f: T): bool {.inline.} =
  ## True unless ``f`` is infinite or NaN.
  abs(f) <= maximumPositiveValue(T)

proc chain[T](x: Dual[T], f0, f1: T): Dual[T] {.inline.} =
  ## ``f(x)`` from ``f`` and ``f'`` evaluated at ``x.re``.
  result.re = f0
  result.dre = if finite(f1): f1 * x.dre else: term(f1, x.dre)

proc chain2[T](x, y: Dual[T], f, fx, fy: T): Dual[T] {.inline.} =
  ## ``f(x, y)`` from its value and partial derivatives at ``(x.re, y.re)``.
  result.re = f
  result.dre =
    if finite(fx) and finite(fy): fx * x.dre + fy * y.dre
    else: term(fx, x.dre) + term(fy, y.dre)

proc inv*[T](x: Dual[T]): Dual[T] =
  ## Reciprocal of dual number ``x``.
  let r = 1 / x.re
  chain(x, r, -r * r)

proc `==` *[T](x, y: Dual[T]): bool =
  ## Compare two dual numbers ``x`` and ``y`` for equality.
  result = x.re == y.re and x.dre == y.dre

proc `+` *[T](x: T, y: Dual[T]): Dual[T] =
  ## Add a real number ``x`` to a dual number ``y``.
  result.re = x + y.re
  result.dre = y.dre

proc `+` *[T](x: Dual[T], y: T): Dual[T] =
  ## Add a dual number ``x`` to a real number ``y``.
  result.re = x.re + y
  result.dre = x.dre

proc `+` *[T](x, y: Dual[T]): Dual[T] =
  ## Add two dual numbers.
  result.re = x.re + y.re
  result.dre = x.dre + y.dre

proc `-` *[T](x: Dual[T]): Dual[T] =
  ## Unary minus for dual number.
  result.re = -x.re
  result.dre = -x.dre

proc `-` *[T](x: T, y: Dual[T]): Dual[T] =
  ## Subtract a dual number ``y`` from a real number ``x``.
  x + (-y)

proc `-` *[T](x: Dual[T], y: T): Dual[T] =
  ## Subtract a real number ``y`` from a dual number ``x``.
  result.re = x.re - y
  result.dre = x.dre

proc `-` *[T](x, y: Dual[T]): Dual[T] =
  ## Subtract two dual numbers.
  result.re = x.re - y.re
  result.dre = x.dre - y.dre

proc `/` *[T](x: Dual[T], y: T): Dual[T] =
  ## Divide dual number ``x`` by real number ``y``.
  result.re = x.re / y
  result.dre = x.dre / y

proc `/` *[T](x: T, y: Dual[T]): Dual[T] =
  ## Divide real number ``x`` by dual number ``y``.
  result = x * inv(y)

proc `/` *[T](x, y: Dual[T]): Dual[T] =
  ## Divide dual number ``x`` by dual number ``y``.
  x * inv(y)

proc `*` *[T](x: T, y: Dual[T]): Dual[T] =
  ## Multiply a real number ``x`` and a dual number ``y``.
  result.re = x * y.re
  result.dre = x * y.dre

proc `*` *[T](x: Dual[T], y: T): Dual[T] =
  ## Multiply a dual number ``x`` with a real number ``y``.
  result.re = x.re * y
  result.dre = x.dre * y

proc `*` *[T](x, y: Dual[T]): Dual[T] =
  ## Multiply ``x`` with ``y`` (dual numbers).
  result.re = x.re * y.re
  result.dre = x.dre * y.re + x.re * y.dre

# Nim infers ``T`` from the first argument, so ``2 * x`` would otherwise look
# for ``Dual[int]``; these let an integer come first, as ``x * 2`` already can.

proc `+` *[T](x: SomeInteger, y: Dual[T]): Dual[T] =
  ## Add an integer ``x`` to a dual number ``y``.
  T(x) + y

proc `-` *[T](x: SomeInteger, y: Dual[T]): Dual[T] =
  ## Subtract a dual number ``y`` from an integer ``x``.
  T(x) - y

proc `*` *[T](x: SomeInteger, y: Dual[T]): Dual[T] =
  ## Multiply an integer ``x`` and a dual number ``y``.
  T(x) * y

proc `/` *[T](x: SomeInteger, y: Dual[T]): Dual[T] =
  ## Divide an integer ``x`` by a dual number ``y``.
  T(x) / y

proc `+=` *[T](x: var Dual[T], y: Dual[T]) =
  ## Add ``y`` to ``x`` (dual numbers).
  x.re += y.re
  x.dre += y.dre

proc `-=` *[T](x: var Dual[T], y: Dual[T]) =
  ## Subtract ``y`` from ``x`` (dual numbers).
  x.re -= y.re
  x.dre -= y.dre

proc `*=` *[T](x: var Dual[T], y: Dual[T]) =
  ## Multiply ``y`` to ``x`` (dual numbers).
  x = x * y

proc `/=` *[T](x: var Dual[T], y: Dual[T]) =
  ## Divide ``x`` by ``y`` in place (dual numbers).
  x = x / y

proc `+=` *[T](x: var Dual[T], y: T) =
  ## Add a real number ``y`` to ``x`` in place.
  x.re += y

proc `-=` *[T](x: var Dual[T], y: T) =
  ## Subtract a real number ``y`` from ``x`` in place.
  x.re -= y

proc `*=` *[T](x: var Dual[T], y: T) =
  ## Multiply ``x`` by a real number ``y`` in place.
  x = x * y

proc `/=` *[T](x: var Dual[T], y: T) =
  ## Divide ``x`` by a real number ``y`` in place.
  x = x / y

proc `$` *(x: Dual): string =
  ## Returns ``x``'s string representation as ``"(re, dre)"``.
  result = "(" & $x.re & ", " & $x.dre & ")"

proc isNormalFloat[T](f: T): bool {.inline.} =
  ## True if ``f`` is finite, nonzero and not subnormal (false for NaN).
  abs(f) >= minimumPositiveValue(T) and abs(f) <= maximumPositiveValue(T)

# ``a^(y-1)`` is ``f/a`` for ``f = a^y``: a division instead of another call
# to ``pow``. That holds to rounding while ``f`` is a normal number and ``a``
# is nonzero; anything else (a zero base, overflow, underflow, NaN) takes the
# slower path with a separate ``pow`` call.

proc pow*[T](x: Dual[T], y: T): Dual[T] =
  ## Dual number ``x`` raised to the power ``y``.
  let
    a = x.re
    f = pow(a, y)
  if a != 0 and isNormalFloat(f):
    return chain(x, f, y * f / a)
  # Guard y == 0 explicitly: at x == 0 the general formula is 0 * inf = NaN.
  chain(x, f, if y == 0: T(0) else: y * pow(a, y - 1))

proc pow*[T](x, y: Dual[T]): Dual[T] =
  ## Dual number ``x`` raised to the power ``y``.
  # The ln(x) term only matters (and is only defined for x > 0) when the
  # exponent itself varies; ``chain2`` drops it when it does not.
  let
    a = x.re
    b = y.re
    f = pow(a, b)
    l = ln(a)
  if a != 0 and isNormalFloat(f):
    # fx is computed exactly as in ``pow(x, b)`` above, so a constant
    # exponent gives bit-identical results either way.
    return chain2(x, y, f, fx = b * f / a, fy = f * l)
  # At a == 0, f * ln(a) is 0 * -inf; where f is zero (b > 0) the true limit
  # is zero.
  chain2(x, y, f,
         fx = if b == 0: T(0) else: b * pow(a, b - 1),
         fy = if f == 0: T(0) else: f * l)

proc pow*[T](x: T, y: Dual[T]): Dual[T] =
  ## Real number ``x`` raised to the dual power ``y``.
  # When f == 0 (x == 0 with y > 0) the base is flat in y, but ln(0) = -inf
  # would make f * ln(x) NaN; the derivative is exactly zero there.
  let f = pow(x, y.re)
  chain(y, f, if f == 0: T(0) else: f * ln(x))

proc sqrt*[T](x: Dual[T]): Dual[T] =
  ## Square root of ``x``.
  let s = sqrt(x.re)
  chain(x, s, 0.5 / s)

proc exp*[T](x: Dual[T]): Dual[T] =
  ## ``e`` raised to the power ``x``.
  let ex = exp(x.re)
  chain(x, ex, ex)

proc ln*[T](x: Dual[T]): Dual[T] =
  ## Natural log of ``x``.
  chain(x, ln(x.re), 1 / x.re)

proc sin*[T](x: Dual[T]): Dual[T] =
  ## Sine of ``x``.
  chain(x, sin(x.re), cos(x.re))

proc cos*[T](x: Dual[T]): Dual[T] =
  ## Cosine of ``x``.
  chain(x, cos(x.re), -sin(x.re))

proc tan*[T](x: Dual[T]): Dual[T] =
  ## Tangent of ``x``.
  let t = tan(x.re)
  chain(x, t, 1 + t * t)

proc arcsin*[T](x: Dual[T]): Dual[T] =
  ## Inverse sine of ``x``.
  let a = x.re
  chain(x, arcsin(a), 1 / sqrt(1 - a * a))

proc arccos*[T](x: Dual[T]): Dual[T] =
  ## Inverse cosine of ``x``.
  let a = x.re
  chain(x, arccos(a), -(1 / sqrt(1 - a * a)))

proc arctan*[T](x: Dual[T]): Dual[T] =
  ## Inverse tangent of ``x``.
  let a = x.re
  chain(x, arctan(a), 1 / (1 + a * a))

proc sinh*[T](x: Dual[T]): Dual[T] =
  ## Hyperbolic sine of ``x``.
  chain(x, sinh(x.re), cosh(x.re))

proc cosh*[T](x: Dual[T]): Dual[T] =
  ## Hyperbolic cosine of ``x``.
  chain(x, cosh(x.re), sinh(x.re))

proc tanh*[T](x: Dual[T]): Dual[T] =
  ## Hyperbolic tangent of ``x``.
  let t = tanh(x.re)
  chain(x, t, 1 - t * t)

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

template constant[T](x: T): Dual[T] =
  ## A dual number with zero derivative.
  Dual[T](re: x, dre: T(0))

template mixedOverloads(name: untyped) =
  ## Generates the ``(Dual, real)`` and ``(real, Dual)`` overloads of a binary
  ## function from its ``(Dual, Dual)`` version, treating the real argument
  ## as a constant.
  proc name*[T](x: Dual[T], y: T): Dual[T] =
    ## Overload taking a real number as the second argument.
    name(x, constant(y))
  proc name*[T](x: T, y: Dual[T]): Dual[T] =
    ## Overload taking a real number as the first argument.
    name(constant(x), y)
  proc name*[T](x: SomeInteger, y: Dual[T]): Dual[T] =
    ## Overload taking an integer as the first argument.
    name(constant(T(x)), y)

# ---------------------------------------------------------------------------
# Comparison
# ---------------------------------------------------------------------------

proc `<` *[T](x, y: Dual[T]): bool =
  ## Orders dual numbers by their real parts.
  x.re < y.re

proc `<=` *[T](x, y: Dual[T]): bool =
  ## Orders dual numbers by their real parts.
  x.re <= y.re

proc `<` *[T](x: Dual[T], y: T): bool =
  ## Compares the real part of ``x`` with ``y``.
  x.re < y

proc `<` *[T](x: T, y: Dual[T]): bool =
  ## Compares ``x`` with the real part of ``y``.
  x < y.re

proc `<=` *[T](x: Dual[T], y: T): bool =
  ## Compares the real part of ``x`` with ``y``.
  x.re <= y

proc `<=` *[T](x: T, y: Dual[T]): bool =
  ## Compares ``x`` with the real part of ``y``.
  x <= y.re

proc `<` *[T](x: SomeInteger, y: Dual[T]): bool =
  ## Compares an integer with the real part of ``y``.
  T(x) < y.re

proc `<=` *[T](x: SomeInteger, y: Dual[T]): bool =
  ## Compares an integer with the real part of ``y``.
  T(x) <= y.re

# ---------------------------------------------------------------------------
# Classification and sign
# ---------------------------------------------------------------------------

proc isNaN*[T](x: Dual[T]): bool =
  ## True if either part of ``x`` is NaN.
  isNaN(x.re) or isNaN(x.dre)

proc signbit*[T](x: Dual[T]): bool =
  ## Sign bit of the real part of ``x``.
  signbit(x.re)

proc sgn*[T](x: Dual[T]): int =
  ## Sign of the real part of ``x`` (-1, 0 or 1).
  sgn(x.re)

proc classify*[T](x: Dual[T]): FloatClass =
  ## Classifies the real part of ``x``.
  classify(float(x.re))

proc almostEqual*[T](x, y: Dual[T]; unitsInLastPlace: Natural = 4): bool =
  ## True if both parts of ``x`` and ``y`` are almost equal (see
  ## ``math.almostEqual``).
  almostEqual(x.re, y.re, unitsInLastPlace) and
    almostEqual(x.dre, y.dre, unitsInLastPlace)

proc abs*[T](x: Dual[T]): Dual[T] =
  ## Absolute value of ``x``.
  if signbit(x.re): -x else: x

proc copySign*[T](x, y: Dual[T]): Dual[T] =
  ## ``x`` with the sign of ``y``.
  result.re = copySign(x.re, y.re)
  result.dre = if signbit(result.re) == signbit(x.re): x.dre else: -x.dre

mixedOverloads(copySign)

# ---------------------------------------------------------------------------
# Powers, roots and logarithms
# ---------------------------------------------------------------------------

proc `^` *[T](x: Dual[T], y: Natural): Dual[T] =
  ## ``x`` raised to the integer power ``y``.
  let a = x.re
  chain(x, a ^ y, if y == 0: T(0) else: T(y) * a ^ (y - 1))

proc `^` *[T](x: Dual[T], y: T): Dual[T] =
  ## ``x`` raised to the real power ``y``; same as ``pow``.
  pow(x, y)

proc `^` *[T](x: T, y: Dual[T]): Dual[T] =
  ## ``x`` raised to the dual power ``y``; same as ``pow``.
  pow(x, y)

proc pow*[T](x: SomeInteger, y: Dual[T]): Dual[T] =
  ## Integer ``x`` raised to the dual power ``y``.
  pow(T(x), y)

proc `^` *[T](x: SomeInteger, y: Dual[T]): Dual[T] =
  ## Integer ``x`` raised to the dual power ``y``; same as ``pow``.
  pow(T(x), y)

proc `^` *[T](x, y: Dual[T]): Dual[T] =
  ## ``x`` raised to the dual power ``y``; same as ``pow``.
  pow(x, y)

proc cbrt*[T](x: Dual[T]): Dual[T] =
  ## Cube root of ``x``.
  let c = cbrt(x.re)
  chain(x, c, 1 / (3 * (c * c)))

proc log10*[T](x: Dual[T]): Dual[T] =
  ## Base 10 logarithm of ``x``.
  chain(x, log10(x.re), 1 / (x.re * ln(T(10))))

proc log2*[T](x: Dual[T]): Dual[T] =
  ## Base 2 logarithm of ``x``.
  chain(x, log2(x.re), 1 / (x.re * ln(T(2))))

proc log*[T](x, base: Dual[T]): Dual[T] =
  ## Logarithm of ``x`` to the base ``base``.
  ln(x) / ln(base)

mixedOverloads(log)

proc hypot*[T](x, y: Dual[T]): Dual[T] =
  ## ``sqrt(x*x + y*y)``.
  let h = hypot(x.re, y.re)
  chain2(x, y, h, fx = x.re / h, fy = y.re / h)

mixedOverloads(hypot)

# ---------------------------------------------------------------------------
# Trigonometric and hyperbolic functions
# ---------------------------------------------------------------------------

proc arctan2*[T](y, x: Dual[T]): Dual[T] =
  ## Angle of the point ``(x, y)``; the arc tangent of ``y / x``.
  let
    a = x.re
    b = y.re
    r2 = a * a + b * b
  # ``chain2``'s first argument is ``y`` here, so its ``fx`` is d/dy.
  chain2(y, x, arctan2(b, a), fx = a / r2, fy = -b / r2)

mixedOverloads(arctan2)

proc arcsinh*[T](x: Dual[T]): Dual[T] =
  ## Inverse hyperbolic sine of ``x``.
  let a = x.re
  chain(x, arcsinh(a), 1 / sqrt(a * a + 1))

proc arccosh*[T](x: Dual[T]): Dual[T] =
  ## Inverse hyperbolic cosine of ``x``.
  let a = x.re
  chain(x, arccosh(a), 1 / sqrt(a * a - 1))

proc arctanh*[T](x: Dual[T]): Dual[T] =
  ## Inverse hyperbolic tangent of ``x``.
  let a = x.re
  chain(x, arctanh(a), 1 / (1 - a * a))

# The reciprocal functions are defined exactly as ``std/math`` defines them, so
# the values agree with the real versions and the derivatives follow from the
# chain rule.

proc cot*[T](x: Dual[T]): Dual[T] =
  ## Cotangent of ``x``.
  inv(tan(x))

proc sec*[T](x: Dual[T]): Dual[T] =
  ## Secant of ``x``.
  inv(cos(x))

proc csc*[T](x: Dual[T]): Dual[T] =
  ## Cosecant of ``x``.
  inv(sin(x))

proc coth*[T](x: Dual[T]): Dual[T] =
  ## Hyperbolic cotangent of ``x``.
  inv(tanh(x))

proc sech*[T](x: Dual[T]): Dual[T] =
  ## Hyperbolic secant of ``x``.
  inv(cosh(x))

proc csch*[T](x: Dual[T]): Dual[T] =
  ## Hyperbolic cosecant of ``x``.
  inv(sinh(x))

proc arccot*[T](x: Dual[T]): Dual[T] =
  ## Inverse cotangent of ``x`` (``arctan(1/x)``, as in ``std/math``).
  arctan(inv(x))

proc arcsec*[T](x: Dual[T]): Dual[T] =
  ## Inverse secant of ``x``.
  arccos(inv(x))

proc arccsc*[T](x: Dual[T]): Dual[T] =
  ## Inverse cosecant of ``x``.
  arcsin(inv(x))

proc arccoth*[T](x: Dual[T]): Dual[T] =
  ## Inverse hyperbolic cotangent of ``x``.
  arctanh(inv(x))

proc arcsech*[T](x: Dual[T]): Dual[T] =
  ## Inverse hyperbolic secant of ``x``.
  arccosh(inv(x))

proc arccsch*[T](x: Dual[T]): Dual[T] =
  ## Inverse hyperbolic cosecant of ``x``.
  arcsinh(inv(x))

proc degToRad*[T](d: Dual[T]): Dual[T] =
  ## Converts ``d`` from degrees to radians.
  d * T(PI / 180)

proc radToDeg*[T](d: Dual[T]): Dual[T] =
  ## Converts ``d`` from radians to degrees.
  d * T(180 / PI)

# ---------------------------------------------------------------------------
# Special functions
# ---------------------------------------------------------------------------

proc digamma*[T: SomeFloat](x: T): T =
  ## The digamma function, the derivative of ``lgamma``. Not part of
  ## ``std/math``; provided because it is needed for the derivatives of
  ## ``gamma`` and ``lgamma``. Returns NaN at the poles (0, -1, -2, ...).
  var x = float64(x)
  if x <= 0 and x == floor(x):
    return T(NaN)
  if x < 0.5:
    # Reflection formula: psi(1 - x) - psi(x) = pi * cot(pi * x)
    return T(digamma(1.0 - x) - PI / tan(PI * x))
  var acc = 0.0
  while x < 10:
    # Recurrence: psi(x) = psi(x + 1) - 1/x
    acc -= 1 / x
    x += 1
  # Asymptotic expansion, accurate to double precision for x >= 10.
  let f = 1 / (x * x)
  acc += ln(x) - 0.5 / x -
    f * (1/12 - f * (1/120 - f * (1/252 - f * (1/240 - f * (1/132 -
      f * 691/32760)))))
  T(acc)

when compiles(erf(1.0)):
  proc erf*[T](x: Dual[T]): Dual[T] =
    ## Error function of ``x``.
    let a = x.re
    chain(x, erf(a), T(2 / sqrt(PI)) * exp(-a * a))

  proc erfc*[T](x: Dual[T]): Dual[T] =
    ## Complementary error function of ``x``.
    let a = x.re
    chain(x, erfc(a), -(T(2 / sqrt(PI)) * exp(-a * a)))

when compiles(gamma(1.0)):
  proc gamma*[T](x: Dual[T]): Dual[T] =
    ## Gamma function of ``x``.
    let g = gamma(x.re)
    chain(x, g, g * digamma(x.re))

  proc lgamma*[T](x: Dual[T]): Dual[T] =
    ## Natural log of the absolute value of the gamma function of ``x``.
    chain(x, lgamma(x.re), digamma(x.re))

# ---------------------------------------------------------------------------
# Rounding and remainders
#
# The rounding functions are piecewise constant, so their derivative is zero
# (it is undefined exactly at the jumps). The remainder functions have the
# form ``x - q*y`` with a piecewise-constant integer ``q``.
# ---------------------------------------------------------------------------

proc floor*[T](x: Dual[T]): Dual[T] =
  ## Largest integer not greater than ``x``; derivative is zero.
  constant(floor(x.re))

proc ceil*[T](x: Dual[T]): Dual[T] =
  ## Smallest integer not less than ``x``; derivative is zero.
  constant(ceil(x.re))

proc trunc*[T](x: Dual[T]): Dual[T] =
  ## ``x`` rounded toward zero; derivative is zero.
  constant(trunc(x.re))

proc round*[T](x: Dual[T]): Dual[T] =
  ## ``x`` rounded to the nearest integer; derivative is zero.
  constant(round(x.re))

proc round*[T](x: Dual[T], places: int): Dual[T] =
  ## ``x`` rounded to ``places`` decimal places; derivative is zero.
  constant(round(x.re, places))

proc remainderFrom[T](x, y: Dual[T], r: T): Dual[T] =
  ## Builds the dual result of a remainder ``r = x - q*y``.
  let q = round((x.re - r) / y.re)
  result.re = r
  result.dre = x.dre - q * y.dre

proc `mod` *[T](x, y: Dual[T]): Dual[T] =
  ## Remainder of ``x / y``, with the sign of ``x`` (C ``fmod``).
  remainderFrom(x, y, x.re mod y.re)

mixedOverloads(`mod`)

proc floorMod*[T](x, y: Dual[T]): Dual[T] =
  ## Remainder of ``x / y``, with the sign of ``y``.
  remainderFrom(x, y, floorMod(x.re, y.re))

mixedOverloads(floorMod)

proc euclMod*[T](x, y: Dual[T]): Dual[T] =
  ## Euclidean remainder of ``x / y``; never negative.
  remainderFrom(x, y, euclMod(x.re, y.re))

mixedOverloads(euclMod)

proc splitDecimal*[T](x: Dual[T]): tuple[intpart: Dual[T], floatpart: Dual[T]] =
  ## Splits ``x`` into integer and fractional parts; the derivative goes to
  ## the fractional part.
  let (ip, fp) = splitDecimal(x.re)
  (intpart: constant(ip), floatpart: Dual[T](re: fp, dre: x.dre))

proc frexp*[T](x: Dual[T]): tuple[frac: Dual[T], exp: int] =
  ## Splits ``x`` into ``frac * 2^exp``; the derivative is scaled with
  ## ``frac``.
  let (_, e) = frexp(x.re)
  (frac: x * pow(T(2), T(-e)), exp: e)

proc frexp*[T](x: Dual[T], exponent: var int): Dual[T] =
  ## Splits ``x`` into ``frac * 2^exponent`` and returns ``frac``.
  let (f, e) = frexp(x)
  exponent = e
  f

# ---------------------------------------------------------------------------
# Sequences
#
# ``sum``, ``cumsum``, ``cumsummed``, ``cumprod``, ``cumproded`` and ``clamp``
# from ``std/math`` work on dual numbers as they are. ``prod`` needs this
# overload because its generic version starts from ``T(1)``.
# ---------------------------------------------------------------------------

proc prod*[T](x: openArray[Dual[T]]): Dual[T] =
  ## Product of the elements of ``x``.
  result = constant(T(1))
  for i in items(x):
    result = result * i

type
  RootNotFoundError* = object of CatchableError
    ## Raised by ``root`` when Newton's method does not converge.

proc root*[T](init: Dual[T], fn: proc(x: Dual[T]): Dual[T],
              maxIter: Positive = 30): T =
  ## Find the root of ``fn`` initialized at ``init`` via Newton's method.
  ##
  ## Converges when ``abs(fn(x)) < 1e-8`` (``1e-4`` for ``float32``). Raises
  ## ``RootNotFoundError`` if that has not happened after ``maxIter``
  ## iterations, which also covers a zero derivative or a NaN along the way.
  ##
  ## The test is on ``fn(x)``, not on ``x``. At a simple root this gives an
  ## answer accurate to about the tolerance. At a repeated root (where ``fn``
  ## and its derivative are both zero, as for ``x*x`` or ``x*x*x`` at 0) ``fn``
  ## is so flat that the test passes while ``x`` is still noticeably off, e.g.
  ## about ``3e-5`` for ``x*x`` and ``1e-3`` for ``x*x*x`` when started at 1.
  let eps = when T is float64: T(1e-8) else: T(1e-4)
  var x = init
  for _ in 1 .. maxIter:
    let fx = fn(x)
    if abs(fx.re) < eps:
      # One more Newton step usually sharpens the answer, but not when the
      # slope is zero (e.g. starting exactly on a repeated root).
      return if fx.dre == 0: x.re else: (x - fx.re / fx.dre).re
    x = x - fx.re / fx.dre
  raise newException(RootNotFoundError,
    "Newton's method did not converge in " & $maxIter & " iterations " &
    "(started at " & $init.re & ", stopped at " & $x.re & ")")
