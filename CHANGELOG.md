# Changelog

## 0.1.0 - 2026-08-21

Version `0.1.0` is published to Mooncakes as `hjn0123/moon-http-range`.

- Added strict Range, Accept-Ranges, and Content-Range parsing.
- Added overflow-safe Int64 decimal handling and configurable limits.
- Added byte-range resolution, normalization, serialization, and coalescing.
- Added response, 416, and multipart metadata planning.
- Added advisory Range request auditing.
- Added If-Range parsing with strong entity-tag comparison (RFC 9110 §13.1.5).
- Added conditional range response planning that ignores Range on validator mismatch.
- Added exact multipart/byteranges body length estimation for Content-Length decisions.
- Added IMF-fixdate HTTP-date parsing and formatting (RFC 9110 §5.6.7).
- Added deterministic CLI commands and six examples.
- Added cross-target tests, generated cases, truncation checks, stress edges, and verification.
- Added strict four-target verification and GitHub Actions CI for the stable release.
