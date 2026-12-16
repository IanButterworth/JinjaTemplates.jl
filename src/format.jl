# Text of numbers, JSON and URLs like in Python.

@nospecialize

"Format a number with a fixed number of decimals."
function fixed(x::Float64, digits::Int)
    isfinite(x) || return isnan(x) ? "nan" : x > 0 ? "inf" : "-inf"
    scaled = round(Int128, abs(x) * 10.0^digits)
    s = lpad(string(scaled), digits + 1, '0')
    sign = signbit(x) ? "-" : ""
    digits == 0 && return sign * s
    return string(sign, s[1:(end - digits)], ".", s[(end - digits + 1):end])
end

"Format a float as Python does."
function float_string(x::Float64)
    isnan(x) && return "nan"
    isinf(x) && return x > 0 ? "inf" : "-inf"
    isinteger(x) && abs(x) < 1e16 && return string(round(Int64, x), ".0")
    s = string(x)
    if 1e-4 <= abs(x) < 1e-3 || 1e6 <= abs(x) < 1e16
        # Julia switches to exponents earlier than Python.
        digits = 0
        while digits < 20 && parse(Float64, fixed(x, digits)) != x
            digits += 1
        end
        return fixed(x, digits)
    end
    m = match(r"^(-?)(\d)\.(\d+)e(-?)(\d+)$", s)
    m === nothing && return s
    mantissa = m[3] == "0" ? string(m[2]) : string(m[2], ".", m[3])
    sign = m[4] == "-" ? "-" : "+"
    return string(m[1], mantissa, "e", sign, lpad(string(m[5]), 2, '0'))
end

function write_json_string(io::IOBuffer, s::String)
    print(io, '"')
    for c in s
        if c == '"' || c == '\\'
            print(io, '\\', c)
        elseif c == '\n'
            print(io, "\\n")
        elseif c == '\r'
            print(io, "\\r")
        elseif c == '\t'
            print(io, "\\t")
        elseif !isvalid(c)
            print(io, "\\ufffd")
        elseif ' ' <= c <= '~'
            print(io, c)
        else
            n = UInt32(c)
            if n > 0xffff
                n -= 0x10000
                print(io, "\\u", string(0xd800 + (n >> 10); base=16))
                print(io, "\\u", string(0xdc00 + (n & 0x3ff); base=16))
            else
                print(io, "\\u", string(n; base=16, pad=4))
            end
        end
    end
    print(io, '"')
    return nothing
end

function write_json(io::IOBuffer, v::Any, indent::Int, level::Int)
    newline(l) = indent > 0 && print(io, '\n', ' '^(indent * l))
    comma = indent > 0 ? "," : ", "
    v = resolve(v)
    if v === nothing || v isa Undefined
        print(io, "null")
    elseif v isa Bool
        print(io, v ? "true" : "false")
    elseif v isa Int64
        print(io, string(v))
    elseif v isa Float64
        print(io, float_string(v))
    elseif v isa String
        write_json_string(io, v)
    elseif v isa Vector{Any}
        isempty(v) && return print(io, "[]")
        print(io, '[')
        for (i, x) in enumerate(v)
            i > 1 && print(io, comma)
            newline(level + 1)
            write_json(io, x, indent, level + 1)
        end
        newline(level)
        print(io, ']')
    elseif v isa Mapping
        isempty(v) && return print(io, "{}")
        print(io, '{')
        first = true
        for (k, x) in v
            first || print(io, comma)
            first = false
            newline(level + 1)
            write_json_string(io, k)
            print(io, ": ")
            write_json(io, x, indent, level + 1)
        end
        newline(level)
        print(io, '}')
    else
        print(io, "null")
    end
    return nothing
end

"Write JSON in the layout of Python's `json.dumps`."
function json(v::Any; indent::Int=0)
    io = IOBuffer()
    write_json(io, v, indent, 0)
    return String(take!(io))
end

@specialize

function is_unreserved(c::UInt8)
    return UInt8('a') <= c <= UInt8('z') || UInt8('A') <= c <= UInt8('Z') ||
           UInt8('0') <= c <= UInt8('9') ||
           c in (UInt8('-'), UInt8('_'), UInt8('.'), UInt8('~'))
end

"Percent-encode, leaving the characters of `safe` alone."
function url_encode(s::String, safe::String="")
    io = IOBuffer()
    for c in codeunits(s)
        if is_unreserved(c) || c in codeunits(safe)
            write(io, c)
        else
            print(io, '%', uppercase(string(c; base=16, pad=2)))
        end
    end
    return String(take!(io))
end
