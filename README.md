# moon-http-range

`moon-http-range` is a strict RFC 9110-oriented HTTP byte-range parser,
resolver, serializer, response planner, and audit toolkit for MoonBit.

- Module: `hjn0123/moon-http-range`
- Version: `0.1.0`
- Status: stable final-acceptance release
- Mooncakes: <https://mooncakes.io/package/hjn0123/moon-http-range>
- Maintainer namespace: `hjn0123`
- Source repository: `https://github.com/hjn0123/moon-http-range`
- Security reporting: see [`docs/security.md`](docs/security.md)

## Overview

The library implements the range semantics that an HTTP server, object store,
download service, media service, or client can reuse. It is deliberately a pure
semantic layer: it accepts header values and representation lengths, and returns
typed values or plans. It does not open files, send network data, or decide an
application's authorization and caching policy.

## Why HTTP Range

Range requests let a recipient ask for selected parts of a representation.
Common uses include resumable downloads, seeking in media, serving large static
objects, and fetching small regions of an archive. Correct handling requires more
than splitting on punctuation: the parser must distinguish invalid syntax from a
valid but unsatisfiable range and must resolve suffix and open-ended forms safely.

## RFC 9110 Scope

The implemented scope covers RFC 9110 Sections 14.1–14.4 and planning metadata
for 14.6, plus status guidance for 206 and 416, If-Range validation from
§13.1.5, IMF-fixdate dates from §5.6.7, and defensive controls related to Range
denial-of-service considerations. See
[`docs/specification-map.md`](docs/specification-map.md) for the implementation
and test map.

## Range Model

`ByteRangeSpec` retains the request form and order:

- `Closed(first, last)` for `0-499`;
- `OpenEnded(first)` for `500-`;
- `Suffix(length)` for `-500`.

Resolved `ConcreteRange` values are inclusive: `[first, last]`. Their length is
`last - first + 1`. Positions and representation lengths use `Int64`.

Unknown range units are represented as `Other(unit)` with their raw range set.
The library never applies byte semantics to an unknown unit.

## Parsing Range

```moonbit
let request = @range.parse_range("bytes=0-499,-100").unwrap()
println(@range.serialize_range(request))
```

`parse_range_with_limits` accepts an explicit `Limits` profile. Decimal values
are accumulated one digit at a time and checked before multiplication, so values
above `9223372036854775807` return `IntegerOverflow` rather than wrapping.

Errors carry a stage, kind, offset, and context. The offset is a zero-based
MoonBit string code-unit offset, not a UTF-8 byte offset.

## Resolving Byte Ranges

```moonbit
let request = @range.parse_range("bytes=500-,-100").unwrap()
let result = @range.resolve_byte_ranges(request, 1_000L).unwrap()
```

Resolution clips a closed range at the representation end, expands an open-ended
range to the end, and maps a suffix range to the final requested bytes. The
result includes satisfiable ranges, the original member count, and the count of
unsatisfiable members.

## Satisfiability

Syntax and satisfiability are separate:

- `bytes=500-400` is syntactically invalid;
- `bytes=500-600` is valid but unsatisfiable for a 100-byte representation;
- `bytes=0-99,9999-10000` is satisfiable for a 1000-byte representation because
  one member is satisfiable;
- `bytes=-0` parses but resolves to no range;
- every byte range is unsatisfiable for a zero-length representation.

## Accept-Ranges

`parse_accept_ranges` handles `none`, `bytes`, and comma-separated range units.
Unit comparison is ASCII case-insensitive. `none` is reserved and cannot be
combined with another unit. `supports_bytes()` and `supports(unit)` provide
queries, while `serialize_accept_ranges` provides deterministic output.

## Content-Range

`parse_content_range` and `serialize_content_range` support:

```text
bytes 0-499/1234
bytes 42-1233/*
bytes */1234
```

For a known complete length, the length must be greater than the last byte
position. `unsatisfied_content_range(length)` creates the value commonly used
with a 416 response. Unknown units are retained without invented semantics.

## Response Planning

`plan_byte_range_response` is a pure helper. Given a parsed request, length, and
caller policy flags, it returns `Ignore`, `Single`, `Multiple`, or
`Unsatisfiable`. `recommended_status()` maps those to 200, 206, 206, and 416.
This is guidance after the caller supplies its HTTP policy; the library does not
control server behavior.

`plan_conditional_range_response` adds an optional If-Range validator: when the
validator does not match the current representation (strong comparison for
tags, exact seconds for dates), the plan is `Ignore` so the caller serves the
full representation per RFC 9110 §13.1.5.

## If-Range and HTTP Dates

`parse_if_range` accepts either an entity-tag (optionally weak-prefixed with
`W/`) or an IMF-fixdate, and normalizes dates to Unix seconds. `if_range_matches`
compares a validator against the current representation using strong
entity-tag comparison (RFC 9110 §8.8.3.2) or exact second equality.

```moonbit
let validator = @range.parse_if_range("\"xyzzy\"").unwrap()
let matches = @range.if_range_matches(validator, "\"xyzzy\"", 0L)
```

`parse_http_date` validates the canonical 29-character IMF-fixdate shape, the
calendar date (including leap years), and the day-of-week, and returns Unix
seconds. `http_date_from_unix` is the inverse formatter and rejects years
outside 0000-9999.

## Multiple Ranges

`plan_multipart_ranges` validates a caller-provided deterministic boundary and
produces per-part range, `Content-Range`, and content length metadata.
`multipart_content_type` creates `multipart/byteranges; boundary=...`.
`estimated_body_length` returns the exact byte length of the framed body
(delimiters, headers, CRLFs, data, and closing delimiter) for a given per-part
Content-Type, suitable for a Content-Length decision. No multipart body is
parsed or streamed.

Server-side helpers are explicit and separate from parsing:
`sort_ranges`, `merge_overlapping_ranges`, `merge_adjacent_ranges`, and
`coalesce_ranges`. Parsing and canonical serialization preserve request order
and never merge members automatically.

## Audit

`audit_range_request` reports advisory findings including excessive counts,
overlap, duplicates, descending order, many small ranges, zero-length suffixes,
large values or headers, adjacent ranges, unknown units, and inefficient sets.
An audit warning does not change parser validity. Resource limits are enforced
separately by `Limits::default()`, `Limits::strict()`, and
`Limits::permissive()`.

## CLI

The executable package is `cmd/range-tool`:

```powershell
moon run cmd/range-tool -- parse --range "bytes=0-499,-100"
moon run cmd/range-tool -- resolve --range "bytes=0-499,-100" --length 1000
moon run cmd/range-tool -- content-range --value "bytes 0-499/1000"
moon run cmd/range-tool -- accept-ranges --value "bytes, exampleunit"
moon run cmd/range-tool -- plan --range "bytes=0-99,900-" --length 1000
moon run cmd/range-tool -- audit --range "bytes=0-0,1-1,2-2,3-3" --length 1000 --details
moon run cmd/range-tool -- if-range --value "Sun, 06 Nov 1994 08:49:37 GMT" --etag "anything" --length 784111777
moon run cmd/range-tool -- stats --range "bytes=0-99"
moon run cmd/range-tool -- version
```

Commands emit deterministic text or JSON. `audit --details` lists every finding
with its kind and context, and an invalid `--length` is reported as an error
instead of being treated as zero. Argument normalization is isolated and tested
because native, JavaScript, and WebAssembly launchers can expose the program
name differently.

## Examples

Six executable examples live under `examples/parse`, `examples/resolve`,
`examples/content_range`, `examples/response_plan`, `examples/if_range`, and
`examples/multipart`.

```powershell
moon run examples/parse --target wasm-gc
moon run examples/resolve --target js
moon run examples/content_range --target native
moon run examples/response_plan --target wasm-gc
moon run examples/if_range --target wasm-gc
moon run examples/multipart --target wasm-gc
```

`examples/if_range` replays a resumable download against matching and stale
validators. `examples/multipart` plans a two-part multipart/byteranges body and
prints its exact estimated length.

## Testing

The suite contains 187 focused named tests, 2,700 deterministic generated cases, and
every-prefix truncation checks. It covers parsing, overflow, limits, resolution,
normalization, headers, planning, audit, CLI normalization, and reconstructed RFC
examples on `wasm`, `wasm-gc`, `js`, and `native`.

Run the fail-fast verification script from PowerShell:

```powershell
powershell -ExecutionPolicy Bypass -File scripts/verify_all.ps1
```

See [`docs/testing.md`](docs/testing.md) and
[`docs/reproduction.md`](docs/reproduction.md).

## Security

Parsing a Range field is not access control. Callers must authorize the selected
representation and guard the cost of reading, buffering, compressing, and
transmitting each part. Use limits before parsing untrusted fields and use the
audit report as one input to server policy. See [`docs/security.md`](docs/security.md).

## Limitations

There is no HTTP server or client, file I/O, networking, persistent validator
state, MIME parser, multipart parser, cache, or authorization system. See
[`docs/limitations.md`](docs/limitations.md).

## Release Status

Version `0.1.0` is the verified final-acceptance release for the
`hjn0123/moon-http-range` module and is published on Mooncakes.

## License

Licensed under Apache License 2.0. See [`LICENSE`](LICENSE). RFC-derived test
fixture attribution is recorded in [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md).
