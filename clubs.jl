struct City
    name::String
    country::String
    latidude::Float64
    longitude::Float64
end

struct Stadium
    capacity::Int32
    name::String
    city::City
end

mutable struct Club
    name::String
    squad::Vector{Player}
    moment::Int8                  # how well it currently is
    city::City
    stadium::Stadium
    logo_path::AbstractString     # a filename
    colors::Vector{String}
    finances::Int32
    followers::Int32
end

name(c::Club) = c.name

function club(player::Player, clubs::Vector{Club})::Union{Club, Nothing}
    for club in clubs
        player in club.squad && return club
    end
    return nothing
end

function side(player::Player, ms::MatchState)::Union{PlaySide, Nothing}
    for side in (home, away)
        team = side === home ? ms.home : ms.away
        player in first.(team.xi) && return side
    end
    return nothing
end

function validate_formation(formation::Formation)
    length(formation) == 11 || throw(ArgumentError("Formation must contain 11 players"))
    formation[1].position == Keeper || throw(ArgumentError("A formation must have exactly one goalkeeper"))
end

function select_best!(squad::Vector{Player}, position::Type{<:AbstractPosition}, side::PlaySide)
    !isempty(squad) || throw(ArgumentError("Not enough players"))

    evaluations = [
        evaluate(p, position, side) for p in squad
    ]

    idx = argmax(evaluations)

    return splice!(squad, idx)
end


function starting_XI(c::Club, formation::Formation)
    squad = copy(c.squad)
    validate_formation(formation)

    xi = Pair{Player, PlayerState}[]
    for slot in formation
        p = select_best!(squad, slot.position, slot.side)
        state = PlayerState(slot, Int8(100), Int8(50)) 
        push!(xi, p => state)
    end
    return xi
end