///|
fn main {
  match @range.parse_range("bytes=0-499,-100") {
    Ok(request) => println(@range.serialize_range(request))
    Err(error) => println(error.to_string())
  }
}
