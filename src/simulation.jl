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

kick!(ms::MatchState) = NothingToDo()
pass!(ms::MatchState) = NothingToDo()

const MAX_RUN_PER_TICK = 5.0   # calibration constant, ~m/tick at speed 100, TICKS_PER_MINUTE=10

"
Simple Algorithm to determine where the player is running
"
function run_direction(ms::MatchState, p::Player)
    dir = direction(possession(ms))
    lateral = p.side === left  ? -dir :
              p.side === right ?  dir : 0

    # forward 3x stronger than lateral
    forward = dir * rand(2.5:0.1:3.5)
    side    = lateral * rand(0.3:0.1:1)
    unit((Float64(forward), Float64(side)))
end

function run!(ms::MatchState)::Outcome
    ball = ms.ball
    p    = owner(ball)
    p === nothing && return NothingToDo()

    speed_factor = 0.7 * (p.speed / 100) + 0.3 * (p.ability / 100)
    max_dist = MAX_RUN_PER_TICK * speed_factor * rand(0.7:0.1:1.3)

    v = run_direction(ms, p)
    ball.x = clamp(ball.x + v[1] * max_dist, -PITCHSIZE_X, PITCHSIZE_X)
    ball.y = clamp(ball.y + v[2] * max_dist, -PITCHSIZE_Y, PITCHSIZE_Y)

    p_state = xi_state(ms, p) # TODO   
    p_state.stamina = max(Int8(0), p_state.stamina - Int8(round(Int, max_dist / 2)))

    return tackle_attempt!(ms)   # ms, not m
end

function tackle_attempt!(ms::MatchState)::Outcome
    ball = ms.ball
    ball_sector = sector(ball, possession(ms))
    attacker = owner(ball)
    challenger = pick_player(ms, flip(side(attacker, ms)))

    severity_if_foul = weighted_pick([
        :minor  => 8,
        :yellow => 2,
        :red    => 1,
    ])

    outcome = weighted_pick([
        Tackled(challenger, attacker) => 0.8 * challenger.strength + 0.2 * challenger.ability, 
        Dribble(attacker, challenger) => 0.8 * attacker.speed + 0.2 * attacker.ability, 
        Foul(challenger, attacker, severity_if_foul) => 0.05 * challenger.strength,
    ])

end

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

    @assert candidate1 != nothing
    @assert candidate2 != nothing

    ball.Owner = weighted_pick([candidate1, candidate2], [rating(candidate1), rating(candidate2)])
    return Ok()
end

function decide_action!(ms::MatchState)
    ball = ms.ball

    # If no one has the ball, pick someone ====
    (owner(ball) === nothing && rand() < .8) && return pick_carrier!
    
    # Exponential decay rule for odds of shooting, TODO - Review ====
    rand() < 0.55 * exp(-0.06 * max(0.0, goal_distance(ball, attack_side) - 12)) && return kick!
    
    # TODO - pressure rule
    rand() < 0.4                                                     && return pass!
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

