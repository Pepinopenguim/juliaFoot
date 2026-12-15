include("match.jl");
include("outcomes.jl");

const TICKS_PER_MINUTE = 10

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

kick!(ms::MatchState) = NothingToDo()
pass!(ms::MatchState) = NothingToDo()

const MAX_RUN_PER_TICK = 5.0   # calibration constant, ~m/tick at speed 100, TICKS_PER_MINUTE=10

function run!(ms::MatchState)::Outcome
    ball = ms.ball
    p    = ball.Owner
    p === nothing && return NothingToDo()

    # speed drives distance; 
    # ability assumes better players do smarter lines
    speed_factor = 0.7 * (p.speed / 100) + 0.3 * (p.ability / 100)
    dist = round(Int, MAX_RUN_PER_TICK * speed_factor * rand(0.7:0.1:1.3))

    dir = direction(ms.possession)
    ball.x = clamp(ball.x + dir * max(1, dist), -PITCHSIZE_X, PITCHSIZE_X)
    ball.y = clamp(ball.y + rand(-2:2), -PITCHSIZE_Y, PITCHSIZE_Y)

    p_state = xi_state(m, p)
    p_state.stamina -= Int8(round(Int, dist / 2))   # running drains stamina

    # challenge chance — ability reduces it, opposing defenders' rating raises it
    return maybe_challenged!(m, p, dist)
end

"
Algorithm to determine which player gets a hold of the ball first
"
function pick_carrier!(ms::MatchState)::Outcome
    ball = ms.ball
    ball.Owner === nothing || return NothingToDo()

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

    return Ok()
end

function decide_action!(ms::MatchState)
    ball = ms.ball
    ball.Owner === nothing                                                 && return pick_carrier!
    sector(ball, ms.possession).third === attacking && rand() < 0.25  && return kick!
    rand() < 0.4                                                           && return pass!
    return run!
end

function simulate!(ms::MatchState)
    # update tick of match
    ms.tick += 1
    ms.tick >= TICKS_PER_MINUTE && begin
        ms.tick = 0
        ms.minute += 1

        if ms.minute >= 90 && (ms.minute - 90 > rand(1:10))
            # simple stoppage time rule
            ms.on = false
        end
    end 


    action = decide_action!(ms)
    outcome = action(ms)
    handle!(outcome)

    
end

function update!(match::Match)
    report(match)
    match
end