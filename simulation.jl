include("match.jl");
include("outcomes.jl");

const TICKS_PER_MINUTE = 3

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

kick!(ms::MatchState) = nothing
pass!(ms::MatchState) = nothing
run!(ms::MatchState)  = nothing

"
Algorithm to determine which player gets a hold of the ball first
"
function pick_carrier!(ms::MatchState)
    ball = ms.ball
    ball.Owner === nothing || return

    possession = ms.possession
    ball_sector = sector(ball, possession)
    xi = possession === home ? ms.home.xi : ms.away.xi

    candidates = Player[]
    weights = Float64[]

    for (player, state) in xi
        slot = state.slot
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

function decide_action!(ms::MatchState)
    ball = ms.ball
    ball.Owner === nothing                                                 && return pick_carrier!
    sector(ball, m.state.possession).third === attacking && rand() < 0.25  && return kick!
    rand() < 0.4                                                           && return pass!
    return run!
end



function simulate!(ms::MatchState)
    action = decide_action!(ms)
    outcome = action(ms)
    handle!(outcome)

    if match.state.minute >= 90 && (match.state.minute - 90 > rand(1:10))
        # simple stoppage time rule
        match.state.on = false
    end
end

function update!(match::Match)

    report(match)
    match
end