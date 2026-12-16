"A program that `juliac --trim` has to be able to compile."
module TrimTest

using JinjaTemplates
using JinjaTemplates: Mapping, render_values

struct Name <: LazyValue end
JinjaTemplates.load(::Name) = "world"

function (@main)(args::Vector{String})
    data = Mapping()
    data["name"] = Name()
    data["items"] = Any[1, 2.5, "a"]
    try
        println(Core.stdout, render_values(Template(args[1]), data))
    catch e
        e isa TemplateError || rethrow()
        println(Core.stdout, "error: ", e.message)
        return 1
    end
    return 0
end

end
