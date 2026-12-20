
"
Simple Algorithm to determine where the player is running
"
function _run_direction(ms::MatchState, p::Player)::NTuple{2, Float64}
    dir = direction(possession(ms))
    lateral = p.side === left  ? -dir :
              p.side === right ?  dir : 0

    # forward ~3x stronger than lateral
    forward = dir * rand(2.5:0.1:3.5)
    lateral_step    = lateral * rand(0.3:0.1:1.5)
    unit((Float64(forward), Float64(lateral_step)))
end

function run!(ms::MatchState)::Outcome
    ball = ms.ball
    p    = owner(ball)
    p === nothing && return NothingToDo()

    speed_factor = 0.7 * (p.speed / 100) + 0.3 * (p.ability / 100)
    max_dist = MAX_RUN_PER_TICK * speed_factor * rand(0.7:0.1:1.3)

    v = _run_direction(ms, p)
    ball.x = clamp(ball.x + v[1] * max_dist, -PITCHSIZE_X, PITCHSIZE_X)
    ball.y = clamp(ball.y + v[2] * max_dist, -PITCHSIZE_Y, PITCHSIZE_Y)

    p_state = state_of(p, ms) 
    p_state.stamina = max(Int8(0), p_state.stamina - Int8(round(Int, max_dist / 2)))

    rand() < clamp(exp(−0.02*goal_distance(ball, side(p, ms))) - 0.2, 0.0, 0.8) && return tackle_attempt!(ms)

    return Ok()
end

function tackle_attempt!(ms::MatchState)::Outcome
    ball = ms.ball
    attacker = owner(ball)
    challenger = pick_player(ms, flip(side(attacker, ms)))

    severity_if_foul = weighted_pick([
        :minor  => 8,
        :yellow => 2,
        :red    => 1,
    ])

    outcome = weighted_pick([
        # Outcome() => (internal weight) * external weight # external weight
        Tackled(challenger, attacker) => (0.8 * challenger.strength + 0.2 * challenger.ability), # 10
        Dribble(attacker, challenger) => (0.8 * attacker.speed      + 0.2 * attacker.ability),   # 10
        Foul(challenger, attacker, severity_if_foul) => (challenger.strength) * .3,              # 3
    ])

    return outcome

end


function kick!(ms::MatchState)
    attacker = 
end
pass!(ms::MatchState) = NothingToDo()