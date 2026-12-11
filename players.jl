abstract type AbstractPosition end

@enum PlaySide left right both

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

const POSITION_COMPATIBILITY = Dict(
    (Keeper, Keeper) => 1.0,

    (Defender, Defender) => 1.0,
    (Defender, Midfielder) => 0.8,
    (Defender, Attacker) => 0.5,

    (Midfielder, Defender) => 0.8,
    (Midfielder, Midfielder) => 1.0,
    (Midfielder, Attacker) => 0.85,

    (Attacker, Defender) => 0.4,
    (Attacker, Midfielder) => 0.8,
    (Attacker, Attacker) => 1.0
)

const POSITION_COMPATIBILITY = Dict(
    (Keeper, Keeper) => 1.0,

    (Defender, Defender) => 1.0,
    (Defender, Midfielder) => 0.8,
    (Defender, Attacker) => 0.5,

    (Midfielder, Defender) => 0.8,
    (Midfielder, Midfielder) => 1.0,
    (Midfielder, Attacker) => 0.85,

    (Attacker, Defender) => 0.4,
    (Attacker, Midfielder) => 0.8,
    (Attacker, Attacker) => 1.0
)

const SIDE_COMPATIBILITY = Dict(
    # If both, goes to fallback on get(), which is 1.0
    (left, left)   => 1.0,
    (left, right)  => 0.85,

    (right, left)  => 0.85,
    (right, right) => 1.0,
)

function performance(
    p::Player{Pos},
    ::Type{Target},
    targetSide::PlaySide
) where {Pos <: AbstractPosition, Target <: AbstractPosition}

    position_score = get(POSITION_COMPATIBILITY, (Pos, Target), 0.1)
    side_score = get(SIDE_COMPATIBILITY, (p.side, targetSide), 1.0)

    position_score * side_score
end

function evaluate(
    p::Player{Pos},
    ::Type{Target},
    preferred_side::PlaySide
) where {Pos <: AbstractPosition, Target <: AbstractPosition}

    rating(p) * performance(p, Target, preferred_side)
end