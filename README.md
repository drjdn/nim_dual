Dual Numbers Library
====================

This repository contains a dual number implemention in
[Nim](https://nim-lang.org).  See the API
[documentation](https://nimble.directory/docs/dual//dual/dual.html) for
more information.  It has a test suite (see Testing below), but I haven't used
it extensively, hence the 0.x version.  There isn't much to it however and it
should function as intended.  Requires Nim 2.0 or later.  Please submit issues if you
find a bug.

If you have no idea what dual numbers are I've provided a brief
[introduction](https://github.com/drjdn/ocaml_dual/blob/master/dual_numbers.pdf).

Installation
------------

As long as you have a recent version of [nimble](https://github.com/nim-lang/nimble) you
can install as follows:
```bash
$ nimble install dual
```

Supported functions
-------------------

Every floating point function in Nim's `std/math` accepts dual numbers and
returns the exact derivative: powers, roots and logarithms (`pow`, `^`, `sqrt`,
`cbrt`, `exp`, `ln`, `log`, `log10`, `log2`), all trigonometric and hyperbolic
functions and their inverses (including `cot`, `sec`, `csc`, `arctan2`, ...),
`hypot`, `erf`, `erfc`, `gamma`, `lgamma`, rounding and remainders (`floor`,
`ceil`, `trunc`, `round`, `mod`, `floorMod`, `euclMod`, `splitDecimal`,
`frexp`), sign and classification (`abs`, `copySign`, `sgn`, `signbit`,
`isNaN`, `classify`, `almostEqual`), `degToRad`/`radToDeg`, and the sequence
helpers (`sum`, `prod`, `cumsum`, `cumprod`, ...). Comparison operators order
dual numbers by their real part, so `min`, `max` and `clamp` work too. A real
`digamma` function is also exported. The integer-only functions (`fac`,
`binom`, `gcd`, `floorDiv`, ...) have no dual counterpart.

An argument whose derivative part is zero (a constant) contributes exactly zero
to the derivative, even where the function is singular. So `x * sqrt(c)` with
`c = dual(0.0, 0.0)` has derivative 0, not NaN, which matters when you
differentiate by one variable at a time while another input sits at such a
point. The formulas are those of the
`hyperdual` package, so `dre` equals
the `e1` part of the same computation on hyper-dual numbers.

Testing
-------

The test suite lives in `tests/` and uses Nim's `unittest` module:
```bash
$ nimble test      # or: make test
$ make release     # run the suite with -d:release
$ make valgrind    # run the suite under valgrind (fails on leaks or memory errors)
```

License
-------

[MIT](https://github.com/drjdn/nim_dual/blob/master/LICENSE.md)
