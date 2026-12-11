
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

struct PositionSlot
    position::Type{<:AbstractPosition}
    side::PlaySide
end

name(c::Club) = c.name

function club_of(player::Player, clubs::Vector{Club})
    for club in clubs
        player in club.squad && return club
    end
    return nothing
end

function validate_formation(formation::Vector{PositionSlot})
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


function Starting_XI(club::Club, formation::Vector{PositionSlot})
    squad = copy(club.squad)
    validate_formation(formation)

    starting_xi = []

    for slot in formation
        push!(starting_xi, select_best!(squad, slot.position, slot.side))
    end

    return starting_xi

end