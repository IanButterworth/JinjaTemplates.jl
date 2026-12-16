# JinjaTemplates.jl

Renders [Jinja](https://jinja.palletsprojects.com) templates in Julia, with the same results as Python's Jinja2. It has no dependencies, doesn't use Python or `eval`, and works in programs compiled with `juliac --trim`.

```julia
using JinjaTemplates

template = Template("""
{% for pkg in packages if pkg.stars > 10 %}
- {{ pkg.name | upper }}{{ " (new)" if pkg.new }}
{% endfor %}
"""; trim_blocks=true)

render(template; packages=[(name="Foo", stars=20, new=true), (name="Bar", stars=3, new=false)])
# "- FOO (new)\n"
```

`render` also takes a dictionary. Invalid templates throw a `TemplateError`.

## What is supported

- **Tags:** `if`, `for` (with `if`, `else` and `loop`), `set`, `macro`, `with`, `filter` and `raw`, comments, and whitespace control with `-` and `+`. The options `trim_blocks` and `lstrip_blocks` work as in Jinja2.
- **Expressions:** all operators, tests, slices, literals, and the common methods of strings, lists and dictionaries. `range`, `dict`, `namespace`, `cycler` and `joiner`.
- **Filters:** all but `filesizeformat`, `pprint`, `random`, `urlize`, `wordwrap` and `xmlattr`.

Other features of Jinja2 throw an `UnsupportedError` that names them: template inheritance and includes, `call` blocks, recursive loops, argument unpacking, `varargs` and `kwargs` in macros, `lipsum`, some methods, tests and `%` formats, integers of more than 64 bits, and extensions. There is no automatic escaping, so use the `escape` filter for values in HTML. Custom filters are not supported.

## Lazy values

Values that are expensive to get can be computed only if a template uses them:

```julia
struct UserName <: LazyValue
    id::Int
end
JinjaTemplates.load(u::UserName) = fetch_user_name(u.id)

render(Template("{{ title }}"); title="Hi", user=UserName(1)) # Doesn't fetch the name
```

## Compiling with `--trim`

Converting arbitrary values can't be compiled with `--trim`. Use `JinjaTemplates.render_values` there, which takes a `JinjaTemplates.Mapping` of values that don't need to be converted. See its docstring and `test/trim`.

## Tests

`test/record_templates.py` renders the templates in `test/templates.txt` with Jinja2, and the tests compare with its results.

## Credits

The language and its behavior are those of [Jinja2](https://github.com/pallets/jinja) by the Pallets project, which this package is not affiliated with. Some error messages are taken from it, see `LICENSE-Jinja2`. This package was written with Claude Code for [TagBot](https://github.com/JuliaRegistries/TagBot).
