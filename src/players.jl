abstract type AbstractPosition end

@enum PlaySide begin
    left
    right
    centered
end

struct Keeper <: AbstractPosition end
struct Defender <: AbstractPosition end
struct Midfielder <: AbstractPosition end
struct Attacker <: AbstractPosition end

"General information, changes accross time but constant along a game"
mutable struct Player{T <: AbstractPosition} 
    name::String
    number::Int8
    speed::Int8
    side::PlaySide
    ability::Int8
    strength::Int8
    age::Int8
end

struct PositionSlot
    position::Type{<:AbstractPosition}
    side::PlaySide
end

const Formation = Vector{PositionSlot}

Formation(fors::AbstractVector{<:Pair}) = [
    PositionSlot(first(p), last(p))
    for p in fors
]

"in-game information."
mutable struct PlayerState
    slot::PositionSlot
    stamina::Int8
    confidence::Int8
end


name(p::Player) = p.name

rating(p::Player{Keeper}) =
    0.5  * p.ability +
    0.35 * p.strength +
    0.15 * p.speed 

rating(p::Player{Defender}) =
    0.5 * p.strength +
    0.3 * p.ability +
    0.2 * p.speed 

rating(p::Player{Midfielder}) =
    0.4 * p.ability +
    0.3 * p.speed +
    0.3 * p.strength 

rating(p::Player{Attacker}) =
    0.4 * p.ability +
    0.4 * p.speed +
    0.2 * p.strength 


const ENUMERATE_POSITION = Dict(
    Keeper => 10,
    Defender => -1,
    Midfielder => 0,
    Attacker => 1,
)

"
Returns a floting number n (0 <= n <= 1) which represents how close
the *Pos* is to the *Target* position

uses ENUMERATE_POSITION to convert <:AbstractPosition into numeric values, for 
simple calculations

Defensive players playing on attacking roles have a less severe reduction in effectiveness

weight(::Type{Pos}, ::Type{Target}) where
        {Pos <: AbstractPosition, Target <: AbstractPosition}
"
function weight(::Type{Pos}, ::Type{Target}) where
        {Pos <: AbstractPosition, Target <: AbstractPosition}
    Pos == Target && return 1.0

    pos_num = ENUMERATE_POSITION[Pos]
    tar_num = ENUMERATE_POSITION[Target]
    delta   = tar_num - pos_num        # signed: + = forward, − = back

    abs(delta) >  2 && return 0.1      # keeper cross-assignments
    abs(delta) == 2 && return delta > 0 ? 0.5 : 0.4
    abs(delta) == 1 && return delta > 0 ? 0.9 : 0.85   # playing forward is easier
    abs(delta) == 0 && return 1.0      # extra fallback for future proofing, should not be called
end


"
Returns a floting number n (0 <= n <= 1) which represents how effective
a player with *side* is when playing on *target_side* position

*side*::Playside

*target_side*::Playside
"
function weight(side::PlaySide, target_side::PlaySide)
    side == target_side && return 1.0
    (side == centered || target_side == centered) && return 1.0
    return 0.85
end

function weight(p::Player{Pos}, ::Type{posTarget}, target_side::PlaySide) where
        {Pos <: AbstractPosition, posTarget <: AbstractPosition}
    weight(Pos, posTarget) * weight(p.side, target_side)
end

function evaluate(
    p::Player{Pos},
    ::Type{Target},
    preferred_side::PlaySide
) where {Pos <: AbstractPosition, Target <: AbstractPosition}

    rating(p) * weight(p, Target, preferred_side)
end