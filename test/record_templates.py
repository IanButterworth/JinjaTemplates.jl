"""Renders `templates.txt` with Jinja2, to test this package against it."""

import json

from pathlib import Path

from jinja2 import Template

HERE = Path(__file__).parent

DATA = {
    "package": "Foo",
    "version": "v1.2.0",
    "previous_release": "v1.1.0",
    "compare_url": "https://github.com/O/Foo.jl/compare/v1.1.0...v1.2.0",
    "version_url": "https://github.com/O/Foo.jl/tree/v1.2.0",
    "sha": "0123456789abcdef0123456789abcdef01234567",
    "custom": "Some *notes*\n\n- a\n- b",
    "backport": False,
    "yanked": False,
    "none": None,
    "pulls": [
        {
            "number": n,
            "title": title,
            "body": body,
            "labels": labels,
            "url": f"https://github.com/O/Foo.jl/pull/{n}",
            "author": {"name": name, "username": user, "url": f"https://gh/{user}"},
            "merger": {"name": "Bob", "username": "bob", "url": "https://gh/bob"},
        }
        for n, title, body, labels, user, name in [
            (3, "feat: Add *x*", "Body\nmore", ["enhancement"], "alice", "Alice A."),
            (10, "fix(io): it's \"broken\" <b>", None, ["bug", "API"], "bob", "Bob"),
            (7, "Überarbeitung 🎉 der doku", "", ["documentation"], "alice", "Alice A."),
            (12, "bump version", "x", [], "bot[bot]", "bot[bot]"),
        ]
    ],
    "issues": [
        {
            "number": 5,
            "title": "Crash",
            "body": "Help",
            "labels": ["bug"],
            "url": "https://github.com/O/Foo.jl/issues/5",
            "author": {"name": "Alice A.", "username": "alice", "url": "https://gh/a"},
            "closer": {},
        }
    ],
}


OPTIONS = [
    {"trim_blocks": trim, "lstrip_blocks": lstrip}
    for trim in (False, True)
    for lstrip in (False, True)
]


def render(source: str, options: dict) -> dict:
    try:
        return {"expected": Template(source, **options).render(DATA)}
    except Exception as e:
        return {"error": str(e)}


def record() -> None:
    cases = [
        {"template": source, "options": options, **render(source, options)}
        for source in (HERE / "templates.txt").read_text().split("\n=====\n")
        for options in OPTIONS
    ]
    text = json.dumps({"data": DATA, "cases": cases}, indent=1, ensure_ascii=False)
    (HERE / "templates.json").write_text(text + "\n")


if __name__ == "__main__":
    record()
