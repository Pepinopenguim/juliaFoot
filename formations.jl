struct PositionSlot
    position::Type{<:AbstractPosition}
    side::PlaySide
end

const Formation = Vector{PositionSlot}

Formation(fors::AbstractVector{<:Pair}) = [
    PositionSlot(first(p), last(p))
    for p in fors
]

formation_4_3_3 = Formation([
    Keeper => centered,
    Defender => left,
    Defender => left,
    Defender => right,
    Defender => right,
    Midfielder => left,
    Midfielder => centered,
    Midfielder => right,
    Attacker => left,
    Attacker => centered,
    Attacker => right,
])