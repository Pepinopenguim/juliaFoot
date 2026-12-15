import Random: rand

include("players.jl")
include("clubs.jl")

"
PitchSize represents half the dimensions of the Pitch.

Respectively, x and y.

Specifically, for each direction, how much the
ball can walk along each axis until its offide.
"
const PITCHSIZE_X = 52
const PITCHSIZE_Y = 35

@enum MatchSide home away
@enum PitchThird defensive middle attacking

function pos_third(::Type{Pos}) where {Pos<:AbstractPosition}
    Pos === Attacker ? attacking :
    Pos === Defender ? defensive :
                                 middle
end

pos_third(third::PitchThird) =
    third === attacking ? Attacker :
    third === defensive ? Defender :
                          Midfielder

struct Sector
    third::PitchThird
    side::PlaySide
end

"
Defines current context of the ball in players

    x, y - coordinates of the ball
        negative x goes to the left
        negative y goes up
        (0,0) represents the center of the field
"
mutable struct Ball
    x::Int8
    y::Int8
    Owner::Union{Nothing, Player}

    function Ball()
        new(0, 0, nothing) 
    end
end

function sector(ball::Ball, match_side::MatchSide)
    dir = match_side === home ? 1 : -1
    sx  = ball.x * dir          # signed in attacking direction
    sy  = ball.y * dir          # mirrors left/right too

    third = sx < -PITCHSIZE_X/3 ? defensive :
            sx >  PITCHSIZE_X/3 ? attacking : middle

    side  = sy < -PITCHSIZE_Y/3 ? left :
            sy >  PITCHSIZE_Y/3 ? right : centered 

    Sector(third, side)
end


"
Current state of the match, variable parameters on time
"
mutable struct MatchState
    home_score::Int8
    away_score::Int8
    minute::Int8
    possession::MatchSide
    ball::Ball
    on::Bool

    function MatchState()
        new(0, 0, 0, home, Ball(), true)
    end
end

"
Defines the match itself
"
mutable struct Match
    home_club::Club
    away_club::Club
    home_xi::Vector{Pair{Player, PositionSlot}}
    away_xi::Vector{Pair{Player, PositionSlot}}
    home_advantage::Bool
    state::MatchState

    function Match(
        home_club::Club,
        away_club::Club,
        home_xi::Vector{Pair{Player, PositionSlot}},
        away_xi::Vector{Pair{Player, PositionSlot}},
        home_advantage::Bool=false
        )
        state = MatchState()
        new(home_club, away_club, home_xi, away_xi, home_advantage, state)
    end
end
Match(home_club::Club, away_club::Club) = Match(home_club, away_club, true)

score(m::Match) = (m.state.home_score, m.state.away_score)

function report(m::Match)
    # Print score ------------------------
    println(
        rpad("$(m.state.minute)'", 3),
        rpad(name(m.home_club), 15),
        rpad(string(score(m)[1]), 3),
        " X ",
        lpad(string(score(m)[2]), 3),
        lpad(name(m.away_club), 15)
    )

    # Ball info ------------------------
    ball = m.state.ball
    println(
        "Ball is at ($(ball.x), $(ball.y))\n",
        rpad(ball.Owner === nothing ? "No one has the ball" : "$(name(ball.Owner)) has the Ball!", 20),
    )
end

function update!(match::Match)

    match.state.minute += 1

    if match.state.minute >= 90 && (match.state.minute - 90 > rand(1:10))
        # simple stoppage time rule
        match.state.on = false
    end

    report(match)
    match
end

function weighted_pick(items, weights)
    total = sum(weights)
    r = rand() * total
    for (i, w) in zip(items, weights)
        r -= w
        r <= 0 && return i
    end
    return last(items)
end
"
Algorithm to determine which player gets a hold of the ball first
"
function pick_carrier!(m::Match)
    ball = m.state.ball
    ball.Owner === nothing || return

    possession = m.state.possession
    ball_sector = sector(ball, possession)
    xi = possession === home ? m.home_xi : m.away_xi

    candidates = Player[]
    weights = Float64[]

    for (player, slot) in xi
        # is it close
        slot.position === Keeper && continue
        
        # how good is the player at his current slot
        performance = rating(player) * weight(player, slot.position, slot.side)

        # how close his supposed position is to the ball
        close_to_ball = weight(slot.position, pos_third(ball_sector.third)) * weight(slot.side, ball_sector.side)
        
        push!(candidates, player)
        push!(weights, close_to_ball * performance)
    end

    isempty(candidates) && return
    ball.Owner = weighted_pick(candidates, weights)

end