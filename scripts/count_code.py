from __future__ import annotations

import re
from pathlib import Path


ROOT = Path(__file__).resolve().parent.parent


def line_count(path: Path) -> int:
    return len(path.read_text(encoding="utf-8").splitlines())


def project_files(pattern: str) -> list[Path]:
    return sorted(
        path
        for path in ROOT.rglob(pattern)
        if "_build" not in path.parts and ".codex-build-project14" not in path.parts
    )


moonbit_files = project_files("*.mbt")
test_files = [path for path in moonbit_files if path.name.startswith("test")]
core_files = [
    path for path in moonbit_files if path.parent == ROOT and not path.name.startswith("test")
]
cli_example_files = [
    path
    for path in moonbit_files
    if not path.name.startswith("test")
    and (ROOT / "cmd" in path.parents or ROOT / "examples" in path.parents)
]

core_loc = sum(map(line_count, core_files))
test_loc = sum(map(line_count, test_files))
cli_examples_loc = sum(map(line_count, cli_example_files))
total_moonbit_loc = sum(map(line_count, moonbit_files))

named_test_pattern = re.compile(r'^\s*test\s+"', re.MULTILINE)
named_tests = sum(
    len(named_test_pattern.findall(path.read_text(encoding="utf-8"))) for path in test_files
)

property_text = (ROOT / "test_property.mbt").read_text(encoding="utf-8")
property_match = re.search(r"case\s*<\s*([0-9_]+)", property_text)
property_cases = int(property_match.group(1).replace("_", "")) if property_match else 0

truncation_text = (ROOT / "test_truncation.mbt").read_text(encoding="utf-8")
truncation_cases = 0
for group in ("ranges", "contents", "accepts"):
    match = re.search(rf"let\s+{group}\s*=\s*\[(.*?)\]", truncation_text, re.DOTALL)
    if match:
        values = re.findall(r'"((?:[^"\\]|\\.)*)"', match.group(1))
        truncation_cases += sum(len(bytes(value, "utf-8").decode("unicode_escape")) + 1 for value in values)

text_files = [
    path
    for path in ROOT.rglob("*")
    if path.is_file()
    and "_build" not in path.parts
    and path != Path(__file__).resolve()
    and path.suffix.lower() in {".mbt", ".md", ".ps1", ".py"}
]
unfinished_pattern = re.compile(r"\b(?:TO" + "DO|FIX" + "ME|XXX)\b", re.IGNORECASE)
unfinished_count = sum(
    len(unfinished_pattern.findall(path.read_text(encoding="utf-8"))) for path in text_files
)

print(f"core files: {len(core_files)}")
print(f"core LOC: {core_loc}")
print(f"test LOC: {test_loc}")
print(f"CLI/examples LOC: {cli_examples_loc}")
print(f"total MoonBit LOC: {total_moonbit_loc}")
print(f"named tests: {named_tests}")
print(f"property cases: {property_cases}")
print(f"truncation cases: {truncation_cases}")
print(f"unfinished marker count: {unfinished_count}")
