# Contributing

Keep changes inside the documented range-semantics scope. HTTP transports, file
serving, persistent validator state, caches, and authorization belong in
integrating projects.

Before proposing a change:

1. add focused tests for valid, invalid, and boundary behavior;
2. keep public parsers no-panic and all numeric positions in `Int64`;
3. preserve the separation between parsing, resolution, normalization, planning,
   and advisory audit;
4. document any behavior or scope change;
5. run `scripts/verify_all.ps1` and ensure its strict four-target gate completes
   successfully.

Do not add time, random, file, or network dependencies to the core library.
