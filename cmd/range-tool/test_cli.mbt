///|
test "cli: option lookup finds an existing value" {
  let args = ["parse", "--range", "bytes=0-9"]
  match option_value(args, "--range") {
    Some(value) => assert_eq(value, "bytes=0-9")
    None => fail("expected option value")
  }
  assert_eq(
    normalize_args(["range-tool", "parse", "--range", "bytes=0-9"])[0],
    "parse",
  )
  assert_eq(
    normalize_args(["node", "range-tool.js", "resolve", "--length", "10"])[0],
    "resolve",
  )
}

///|
test "cli: required reports a missing option" {
  match required(["parse"], "--range") {
    Err(error) => assert_eq(error, "missing option --range")
    Ok(_) => fail("expected missing option")
  }
}

///|
test "cli: Int64 parser accepts representation lengths" {
  match parse_i64("9223372036854775807") {
    Ok(value) => assert_eq(value, @int64.MAX_VALUE)
    Err(_) => fail("expected Int64")
  }
}

///|
test "cli: Int64 parser rejects malformed values" {
  match parse_i64("1KiB") {
    Err(error) => assert_eq(error, "invalid Int64: 1KiB")
    Ok(_) => fail("expected malformed Int64")
  }
}
