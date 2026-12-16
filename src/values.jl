# Values that templates work with: `nothing`, `Bool`, `Int64`, `Float64`, `String`,
# `Vector{Any}`, `Mapping` and the types below.

"""
    Mapping()

A dictionary in a template. It has strings as keys, and keeps the order in which they were
added.
"""
struct Mapping <: AbstractDict{String,Any}
    index::Dict{String,Int}
    keys::Vector{String}
    values::Vector{Any}
end
Mapping() = Mapping(Dict{String,Int}(), String[], Any[])

Base.length(m::Mapping) = length(m.keys)
Base.haskey(m::Mapping, key::String) = haskey(m.index, key)
Base.iterate(m::Mapping, i::Int=1) =
    i > length(m) ? nothing : (Pair{String,Any}(m.keys[i], m.values[i]), i + 1)

# Compiled once for all types, as calls with values of type `Any` can't be resolved with
# `--trim` otherwise.
@nospecialize
function Base.get(m::Mapping, key::String, default::Any)
    i = get(m.index, key, 0)
    return i == 0 ? default : m.values[i]
end

function Base.setindex!(m::Mapping, value::Any, key::String)
    i = get(m.index, key, 0)
    if i == 0
        push!(m.keys, key)
        push!(m.values, value)
        m.index[key] = length(m.keys)
    else
        m.values[i] = value
    end
    return m
end
@specialize

"A name or attribute that does not exist."
struct Undefined
    name::String
end

struct TemplateTuple
    items::Vector{Any}
end

"""
    LazyValue

A value that is expensive to get, and is only computed if a template uses it. Subtypes
implement [`JinjaTemplates.load`](@ref).
"""
abstract type LazyValue end

"""
    load(value::LazyValue)

Get the value that a [`LazyValue`](@ref) stands for, as one of the types that
[`render_values`](@ref) accepts. This is called at every use of the value, so it should
keep results that are expensive to get again.
"""
function load end

@nospecialize
resolve(v::Any)::Any = v isa LazyValue ? load(v) : v
@specialize

convert_value(v::Union{Nothing,Bool,LazyValue}) = v
convert_value(::Missing) = nothing
convert_value(v::Integer) = Int64(v)
convert_value(v::AbstractFloat) = Float64(v)
convert_value(v::Union{AbstractString,AbstractChar,Symbol}) = string(v)
convert_value(v::AbstractVector) = Any[convert_value(x) for x in v]
convert_value(v::Tuple) = TemplateTuple(Any[convert_value(x) for x in v])
function convert_value(v::Union{AbstractDict,NamedTuple,Base.Pairs})
    m = Mapping()
    for (k, x) in pairs(v)
        m[string(k)] = convert_value(x)
    end
    return m
end
convert_value(v) = throw(ArgumentError("templates can't use values of type $(typeof(v))"))
