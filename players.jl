abstract type AbstractPosition end

@enum PlaySide left right centered

struct Keeper <: AbstractPosition end
struct Defender <: AbstractPosition end
struct Midfielder <: AbstractPosition end
struct Attacker <: AbstractPosition end

mutable struct Player{T <: AbstractPosition} 
    name::String
    number::Int8
    speed::Int8
    side::PlaySide
    ability::Int8
    strength::Int8
    age::Int8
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


const SIDE_COMPATIBILITY = Dict(
    # fallback = 1.0, affects centered
    (left, left)   => 1.0,
    (left, right)  => 0.85,

    (right, left)  => 0.85,
    (right, right) => 1.0,
)

function weight(side::PlaySide, target_side::PlaySide)
    side == target_side && return 1.0
    (side == centered || target_side == centered) && return 1.0
    return 0.85
end

function performance(
    p::Player{Pos},
    ::Type{Target},
    target_side::PlaySide
) where {Pos <: AbstractPosition, Target <: AbstractPosition}

    position_score = weight(Pos, Target)
    side_score = get(SIDE_COMPATIBILITY, (p.side, target_side), 1.0)

    position_score * side_score
end

function evaluate(
    p::Player{Pos},
    ::Type{Target},
    preferred_side::PlaySide
) where {Pos <: AbstractPosition, Target <: AbstractPosition}

    rating(p) * performance(p, Target, preferred_side)
end