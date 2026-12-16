using JinjaTemplates
using JinjaTemplates: Mapping, render_values
using JSON: JSON
using Test

# Results of Jinja2, made by `record_templates.py`.
const RECORDED = JSON.parsefile(joinpath(@__DIR__, "templates.json"))

try_render(source, options) =
    try
        template = Template(
            source; trim_blocks=options["trim_blocks"], lstrip_blocks=options["lstrip_blocks"]
        )
        render(template, RECORDED["data"])
    catch e
        e isa TemplateError || rethrow()
        e
    end

mutable struct Counter <: LazyValue
    loads::Int
end
JinjaTemplates.load(c::Counter) = (c.loads += 1; "loaded")

@testset "JinjaTemplates" begin
    @testset "$(first(case["template"], 60))" for case in RECORDED["cases"]
        result = try_render(case["template"], case["options"])
        if haskey(case, "expected")
            @test result == case["expected"]
        else
            @test result isa TemplateError
        end
    end

    @testset "values" begin
        t = Template("{{ x }}")
        @test render(t; x=SubString("éa", 1, 1)) == "é"
        @test render(t; x=:a) == "a"
        @test render(t; x=0x03) == "3"
        @test render(t; x=1.5f0) == "1.5"
        @test render(t; x=missing) == render(t; x=nothing) == "None"
        @test render(t; x=(1, "a")) == "(1, 'a')"
        @test render(t; x=[(a=1, b=[true])]) == "[{'a': 1, 'b': [True]}]"
        @test render(t, Dict(:x => 2)) == "2"
        @test render(t) == ""
        m = Mapping()
        m["x"] = Any[1]
        @test render_values(t, m) == "[1]"
        @test render(Template("{{ x }}"); x=(b=1, a=2)) == "{'b': 1, 'a': 2}"
        @test_throws ArgumentError render(t; x=1im)
    end

    @testset "lazy values" begin
        c = Counter(0)
        @test render(Template("{{ y }}"); x=c, y=1) == "1"
        @test c.loads == 0
        @test render(Template("{{ x | upper }}"); x=c) == "LOADED"
        @test c.loads == 1
    end

    @testset "errors" begin
        @test_throws UnsupportedError("the 'extends' tag") Template("{% extends 'a' %}")
        @testset "$source" for source in [
            "{{ x | wordwrap }}", "{{ x is callable }}", "{{ [x] | select('callable') }}",
            "{{ '%(a)s' % {'a': 1} }}", "{{ '%x' % 255 }}", "{{ 'a'.center(5) }}",
            "{{ {}.setdefault('a', 1) }}", "{{ [].sort() }}", "{{ lipsum() }}",
            "{{ 99999999999999999999 }}",
            "{% macro m() %}{{ varargs }}{% endmacro %}{{ m(1) }}",
        ]
            @test_throws UnsupportedError render(Template(source); x=1)
        end
        @test render(Template("{% macro m(kwargs) %}{{ kwargs }}{% endmacro %}{{ m(1) }}")) == "1"
        @test render(Template("{{ '%%(a)' % () }}")) == "%(a)"
        @test sprint(showerror, TemplateError("a")) == "TemplateError: a"
        @test sprint(showerror, UnsupportedError("a")) ==
              "UnsupportedError: the template uses a, which is not supported"
    end
end
