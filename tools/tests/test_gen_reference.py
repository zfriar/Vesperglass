"""Tests for the docs Reference generator (specs/008-quality.md PUB-7, QA-1/QA-3)."""
import xml.etree.ElementTree as ET
from pathlib import Path

from hypothesis import given, strategies as st

import gen_reference

HEADER = """#pragma once
// A tiny header: the file comment.
#include <vector>

namespace demo {

// A point.
struct Point {
    double x, y;
    // Distance from the origin.
    double norm() const { double local(3.0); return local; }
};

// Sum of many values,
// across two comment lines.
inline double total(const std::vector<double>& values,
                    double start = 0.0) {
    std::vector<double> copy(values.size());
    return start;
}

class Holder {
public:
    Holder(int a, int b)
        : a_(a), b_(b) {
        helper(a);
    }
private:
    int a_, b_;
};

}  // namespace demo
"""


def test_cpp_entries_keep_declarations_and_skip_function_bodies():
    file_comment, entries = gen_reference.cpp_entries(HEADER)
    decls = dict(entries)
    assert file_comment == "A tiny header: the file comment."
    assert decls["struct Point"] == "A point."
    assert decls["double norm() const"] == "Distance from the origin."
    assert decls["inline double total(const std::vector<double>& values, double start = 0.0)"] == (
        "Sum of many values, across two comment lines.")
    assert "class Holder" in decls and "Holder(int a, int b)" in decls
    # Statements inside bodies look like declarations but are not API.
    assert not any("copy" in d or "local" in d or "helper" in d for d in decls)


def test_gdscript_page_lists_documented_and_public_members(tmp_path: Path):
    root = ET.Element("class", name="Thing", inherits="RefCounted")
    ET.SubElement(root, "brief_description").text = "A thing | with a pipe."
    methods = ET.SubElement(root, "methods")
    public = ET.SubElement(methods, "method", name="act")
    ET.SubElement(public, "return", type="int")
    ET.SubElement(public, "param", index="0", name="speed", type="float", default="1.0")
    ET.SubElement(public, "description").text = "Does the thing."
    ET.SubElement(ET.SubElement(methods, "method", name="_hidden"), "return", type="void")
    ET.ElementTree(root).write(tmp_path / "Thing.xml")
    ET.ElementTree(ET.Element("class", name="tests--x.gd")).write(tmp_path / "tests--x.gd.xml")
    page = gen_reference.gdscript_page(tmp_path)
    assert "`act(speed: float = 1.0) -> int`" in page and ": Does the thing." in page
    assert "_hidden" not in page and "tests/x.gd" not in page
    assert "A thing \\| with a pipe." in page


@given(st.sampled_from(["verified", "implemented", "partial", "proposed", "superseded"]),
       st.text(alphabet=" (;:,)abcdefgh-", max_size=30))
def test_status_word_reads_the_leading_status(word, rest):
    assert gen_reference.status_word(f"{word} {rest}") == word
    assert gen_reference.status_word(f"**{word}**: {rest}") == word


@given(st.floats(0.0, 100.0))
def test_bar_is_ten_cells_and_monotone(percent):
    cells = gen_reference.bar(percent)
    assert len(cells) == 10
    assert cells.count("█") == round(percent / 10)


def test_spec_rows_and_citations_read_the_repo():
    root = Path(__file__).resolve().parents[2]
    rows = gen_reference.spec_rows(root)
    ids = [r[0] for r in rows]
    assert "PRO-5" in ids and len(ids) == len(set(ids))
    assert "tests/traversal_test.gd" in gen_reference.citations(root)["PRO-5"]
