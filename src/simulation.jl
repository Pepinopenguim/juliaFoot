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
        rpad(owner(ball) === nothing ? "No one has the ball" : "$(name(owner(ball))) has the Ball!", 20),
    )
end

const MAX_RUN_PER_TICK = 5.0   # calibration constant, ~m/tick at speed 100, TICKS_PER_MINUTE=10


"""
    pick_player(ms::MatchState, side::MatchSide)::Union{Player,Nothing}

Weighted pick of the player most likely to be near the ball,
from `side`'s XI. Returns `nothing` if no eligible player exists.

# Arguments
- `ms`: current match state
- `side`: which team's XI to choose from (`home` or `away`)

# Returns
Player most likely closest to the ball, or `nothing` if none are eligible.
"""
function pick_player(ms::MatchState, side::MatchSide)::Union{Player,Nothing}
    ball = ms.ball
    ball_sector = sector(ball, side)
    xi = side === home ? ms.home.xi : ms.away.xi

    candidates = Player[]
    weights    = Float64[]

    for (player, state) in xi
        slot = state.slot
        slot.position === Keeper && continue

        performance   = rating(player) * weight(player, slot.position, slot.side)
        close_to_ball = weight(slot.position, pos_third(ball_sector.third)) *
                        weight(slot.side,     ball_sector.side)

        push!(candidates, player)
        push!(weights, close_to_ball * performance)
    end

    isempty(candidates) && return nothing
    return weighted_pick(candidates, weights)
end

"""
    pick_carrier!(ms::MatchState, new_possession::MatchSide)::Outcome

Outcome rule

uses pick_player to select new owner of ball

# Arguments
- `ms`: current match state
- `new_possession`: Which side gets the ball. Should already be defined before calling this function, by a rule of its own, when ball is loose

# updates
ball.owner

# Returns
Outcome, either {Ok, NothingToDo}()
"""
function pick_carrier!(ms::MatchState, new_possession::MatchSide)::Outcome
    ball = ms.ball
    owner(ball) === nothing || return NothingToDo()

    carrier = pick_player(ms, new_possession)
    carrier === nothing && return NothingToDo()

    ball.Owner = carrier
    return Ok()
end

function pick_carrier!(ms::MatchState)::Outcome
    ball = ms.ball
    owner(ball) === nothing || return NothingToDo()

    candidate1 = pick_player(ms, home)
    candidate2 = pick_player(ms, away)

    @assert candidate1 !== nothing
    @assert candidate2 !== nothing

    ball.Owner = weighted_pick([
        candidate1 => rating(candidate1),
        candidate2 => rating(candidate2),
    ])
    
    return Ok()
end

# Exponential decay rule for odds of shooting, TODO - Review ====
shoot_rule()::Bool = rand() < 0.55 * exp(-0.06 * max(0.0, goal_distance(ball, attack_side) - 12))

pressure_rule()::Bool = rand() < 0.4 # TODO

function decide_action!(ms::MatchState)
    ball = ms.ball

    # If no one has the ball, pick someone, sometimes ====
    (owner(ball) === nothing && rand() < .8) && return pick_carrier!
    
    shoot_rule() && return kick!
    pressure_rule() && return pass!
    
    
    return run!
end

function update!(ms::MatchState)
    # update tick of match
    ms.tick += 1
    ms.tick >= TICKS_PER_MINUTE && begin
        ms.tick = 0
        ms.minute += 1

        # stoppage time rule
        if ms.minute >= 90 && (ms.minute - 90 > rand(1:10))
            ms.on = false
        end
    end 


    action = decide_action!(ms)
    outcome = action(ms)
    handle!(outcome)

    
end

