# Changelog

## 0.5.0

Built and tested on Erlang/OTP 29.

### Changed

- Dependencies come from Leapsight's forks, built for OTP 29: `riakc`
  `leapsight-3.1.0` (with `riak_pb` `leapsight-3.1.0`) and `riak_pool` 0.4.0.
- `babel_set`: the latest pending operation on an element wins. Adding an
  element drops a pending removal of it, and removing an element drops a
  pending addition. `value/1`, `is_element/2`, `size/1` and the Riak
  operation agree after any sequence of adds and removes.
- `babel:module/1` and `babel:riak_type/1` use `try` instead of the deprecated
  `catch` expression.

### Fixed

- `babel_set:del_element/2` and `del_elements/2` increased `size/1`: removing
  one element from a set of two gave a size of 3.
- `babel_set:add_element/2` after `del_element/2` of the same element, in one
  update, lost the add: the element stayed out of `value/1`.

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
