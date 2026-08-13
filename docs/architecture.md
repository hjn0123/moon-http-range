# Architecture

The project is a single reusable library package plus executable consumers.
Dependencies point inward toward the semantic model and never toward I/O.

1. `token.mbt` and `decimal.mbt` provide ASCII token, OWS, UTF-8 length, and
   overflow-safe decimal primitives.
2. `error.mbt`, `limits.mbt`, and `model.mbt` define shared contracts.
3. `range_parser.mbt`, `accept_ranges.mbt`, and `content_range.mbt` turn header
   values into typed syntax while retaining unknown range-unit data.
4. `resolver.mbt` maps byte specs to inclusive concrete intervals.
5. `normalize.mbt` and `serializer.mbt` supply explicit transformations.
6. `response_plan.mbt` and `multipart_plan.mbt` produce pure response metadata.
7. `audit.mbt` adds advisory observations without changing validity.

The parser does not sort or coalesce. The resolver preserves member order and
reports both satisfiable and unsatisfiable counts. Planning decides neither HTTP
preconditions nor authorization; the caller provides the relevant policy flags.

All byte positions use `Int64`. Public parsers return `Result` and are tested with
malformed, overflow, non-ASCII, control-character, and truncated inputs.
