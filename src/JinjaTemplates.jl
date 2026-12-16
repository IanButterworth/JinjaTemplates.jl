"""
Renders Jinja templates with the same results as Python's Jinja2.

    render(Template("Hello {{ name | title }}!"); name="world")
"""
module JinjaTemplates

export Template, render, TemplateError, UnsupportedError, LazyValue

"An invalid template, or an error while rendering it."
struct TemplateError <: Exception
    message::String
end
Base.showerror(io::IO, e::TemplateError) = print(io, "TemplateError: ", e.message)

"A template uses a feature of Jinja2 that this package does not have."
struct UnsupportedError <: Exception
    feature::String
end
Base.showerror(io::IO, e::UnsupportedError) =
    print(io, "UnsupportedError: the template uses ", e.feature, ", which is not supported")

include("values.jl")
include("format.jl")
include("parse.jl")
include("evaluate.jl")

end
