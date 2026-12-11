import Random: rand

include("players.jl")
include("clubs.jl")
"
PitchSize represents half the dimensions of the Pitch.

Respectively, x and y.

Specifically, the define, for each direction, how much the
ball can walk along each axis until its offide.
"
const PitchSize = (52, 35) 

@enum Side home away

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

"
Current state of the match, variable parameters on time
"
mutable struct MatchState
    home_score::Int8
    away_score::Int8
    minute::Int8
    possession::Side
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
    home_advantage::Bool
    state::MatchState

    function Match(home_club::Club, away_club::Club, home_advantage::Bool)
        state = MatchState()
        new(home_club, away_club, home_advantage, state)
    end
end
Match(home_club::Club, away_club::Club) = Match(home_club, away_club, true)

score(m::Match) = (m.state.home_score, m.state.away_score)

function report(m::Match)
    println(
        rpad("$(m.state.minute)'", 3),
        rpad(name(m.home_club), 15),
        rpad(score(m)[1], 3),
        " X ",
        lpad(score(m)[2], 3),
        lpad(name(m.away_club), 15)
    )
end

function update!(ms::MatchState)
    ms.minute += 1

    if ms.minute >= 90
        # simple stoppage time rule
        if (ms.minute - 90 > rand(1:10)) ms.on = false end
    end

end

function update!(match::Match)
    report(match)

    update!(match.state)

    match
end

