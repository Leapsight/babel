# Changelog

## 0.4.8

### Added

- `babel:get/4` takes the option `missing_spec => error | ignore`. With
  `ignore`, a field of a stored map that the type spec does not name is left
  out of the returned `babel_map`, at any depth, instead of raising
  `{missing_spec, Key}`. This lets an application read objects written by a
  version whose type spec has fields it lacks. The default stays `error`.

### Fixed

- `babel_map:from_riak_map/2` passed the option as `missing_specs`, which
  `from_riak_map/3` does not read. It now passes `missing_spec => error`.
- `babel_map:from_riak_map/3` reads a nested map with its parent's options.
  Before, `missing_spec => ignore` applied to the top level only, and an
  unknown field inside a nested map still raised `{missing_spec, Key}`.
