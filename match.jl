"
PitchSize represents half the dimensions of the Pitch.

Respectively, x and y.

Specifically, for each direction, how much the
ball can walk along each axis until its offide.
"
const PITCHSIZE_X = 52
const PITCHSIZE_Y = 35

@enum MatchSide home away

direction(side::MatchSide) = side === home ? 1 : -1

@enum PitchThird defensive middle attacking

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

distance(ball::Ball, point::NTuple{2, Float64}) = √( (point[1] - ball.x)^2 + (point[2] - ball.y)^2 )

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
    score::Int8
    subs_used::Int8
end

function TeamState(c::Club, formation::Formation)
    xi = starting_XI(c, formation)
    bench = [p for p in c.squad if p ∉ Set(first.(xi))]
    TeamState(xi, bench, Player[], Int8(0), Int8(0))
end

mutable struct MatchState
    home::TeamState
    away::TeamState
    minute::Int8
    ticks::Int8
    possession::MatchSide
    ball::Ball
    on::Bool
end

MatchState(home::TeamState, away::TeamState) = begin
    MatchState(
        home, 
        away,
        0,
        0,
        home,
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
    home::Pair{Club, Formation},
    away::Pair{Club, Formation},
) = Match(
    MatchFixture(home[1], away[1], false, Int8(0)),
    MatchState(
        TeamState(home[1], home[2]),
        TeamState(away[1], away[2]),
    )
)

score(m::Match) = (m.state.home.score, m.state.away.score)


function weighted_pick(items, weights)
    total = sum(weights)
    r = rand() * total
    for (i, w) in zip(items, weights)
        r -= w
        r <= 0 && return i
    end
    return last(items)
end
