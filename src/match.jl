
"
PitchSize represents half the dimensions of the Pitch.

Respectively, x and y.

Specifically, for each direction, how much the
ball can walk along each axis until its offide.
"
const PITCHSIZE_X = 52
const PITCHSIZE_Y = 35

@enum MatchSide begin
    home
    away
end 

direction(side::MatchSide) = side === home ? 1 : -1
flip(side::MatchSide)      = side === home ? away : home

@enum PitchThird begin
    defensive
    middle
    attacking
end

pos_third(::Type{Attacker}) = attacking
pos_third(::Type{Midfielder}) = middle
pos_third(::Type{Defender}) = defensive

function pos_third(pt::PitchThird)
    pt === attacking && return Attacker
    pt === middle    && return Midfielder
    pt === defensive && return Defender
    throw(ArgumentError("Invalid third selected: $pt of type $(Type(pt))"))
end

struct Sector
    third::PitchThird
    side::PlaySide
end

locate(s::Sector, ms::MatchSide) = begin
    # center position of sector
    third = s.third
    side = s.side

    x_coord = third === middle    ? 0                               :
              third === attacking ? 2/3*PITCHSIZE_X * direction(ms) :
                                   -2/3*PITCHSIZE_X * direction(ms)

    # Note: negative y is upwards
    y_coord = side === centered ? 0                               :
              side === left     ? -2/3*PITCHSIZE_Y * direction(ms) :
                                   2/3*PITCHSIZE_Y * direction(ms)

    return (x_coord, y_coord)
end

"
Defines current context of the ball in players

    x, y - coordinates of the ball
        negative x goes to the left
        negative y goes up
        (0,0) represents the center of the field
"
mutable struct Ball
    x::Float64
    y::Float64
    Owner::Union{Nothing, Player}

    function Ball()
        new(0, 0, nothing) 
    end
end

owner(ball::Ball) = ball.Owner
Base.first(ball::Ball) = ball.x
Base.last(ball::Ball) = ball.y

locate(ball::Ball) = (ball.x, ball.y)

function sector(ball::Ball, match_side::MatchSide)
    dir = direction(match_side)
    sx  = ball.x * dir          # signed in attacking direction
    sy  = ball.y * dir          # mirrors left/right too

    third = sx < -PITCHSIZE_X/3 ? defensive :
            sx >  PITCHSIZE_X/3 ? attacking : middle

    side  = sy < -PITCHSIZE_Y/3 ? left :
            sy >  PITCHSIZE_Y/3 ? right : centered 

    Sector(third, side)
end


distance(ball::Ball, point::NTuple{2, <:Real}) =
    hypot(
        first(ball) - first(point),
        last(ball) - last(point)
    )

distance(point_a::NTuple{2, <:Real}, point_b::NTuple{2, <:Real}) = begin
    hypot(
        first(point_a) - first(point_b),
        last(point_a) -  last(point_b),
    )
end

unit(point::NTuple{2, Float64}) = begin
    mag = distance((0, 0), point)
    return (first(point) / mag, last(point) / mag)
end

goal_distance(ball::Ball, attack_side::MatchSide) = distance(ball, (direction(attack_side) * PITCHSIZE_X, 0))


"
Umutable information on the match
"
struct MatchFixture
    home_club::Club
    away_club::Club
    home_advantage::Bool
    max_subs::Int8
end

mutable struct TeamState
    xi::Vector{Pair{Player, PlayerState}}
    bench::Vector{Player}
    subbed_off::Vector{Player}
    side::MatchSide
    score::Int8
    subs_used::Int8

    function TeamState(c::Club, formation::Formation, side::MatchSide)
        xi = starting_XI(c, formation)
        bench = [p for p in c.squad if p ∉ Set(first.(xi))]
        new(xi, bench, Player[], side, Int8(0), Int8(0))
    end
end

mutable struct MatchState
    home::TeamState
    away::TeamState
    minute::Int8
    ticks::Int8
    ball::Ball
    on::Bool
end

function state_of(p::Player, ms::MatchState)::Union{PlayerState, Nothing}
    for team in (ms.home, ms.away)
        for (player, state) in team.xi
            player === p && return state
        end
    end
    return nothing
end

function side_of(player::Player, ms::MatchState)::Union{MatchSide, Nothing}
    for side in (home, away)
        team = side === home ? ms.home : ms.away
        player in first.(team.xi) && return side
    end
    return nothing
end

possession(ms::MatchState)::MatchSide = side_of(owner(ms.ball))


MatchState(home_state::TeamState, away_state::TeamState) = begin
    MatchState(
        home_state, 
        away_state,
        0,
        0,
        Ball(),
        true
    )
end

mutable struct Match
    fixture::MatchFixture
    state::MatchState
end

"
Match(
    home::Pair{Club, Formation},
    away::Pair{Club, Formation}
)
"
Match(
    home_pair::Pair{Club, Formation},
    away_pair::Pair{Club, Formation},
) = Match(
    MatchFixture(home_pair[1], away_pair[1], false, Int8(0)),
    MatchState(
        TeamState(home_pair[1], home_pair[2], home),
        TeamState(away_pair[1], away_pair[2], away),
    )
)

state_of(m::Match)::MatchState = m.state


score(m::Match) = (m.state.home.score, m.state.away.score)

