abstract type Outcome end

struct NothingToDo <: Outcome end

struct Ok <: Outcome end

struct GoalKick <: Outcome
    shooter::Player
end

struct CornerKick <: Outcome
    side::PlaySide
end

struct ThrowIn <: Outcome
    side::PlaySide
    x::Int8
end

struct Tackled <: Outcome
    by::Player
    on::Player
end

struct Dribble <: Outcome
    by::Player
    on::Player
end

struct ShotSaved <: Outcome
    by::Player
end

struct Blocked <: Outcome
    by::Player
end

struct Intercepted <: Outcome
    by::Player
end

struct Foul <: Outcome
    offender::Player
    victim::Player
    severity::Symbol      # :minor, :yellow, :red
end

struct ShotGoal <: Outcome
    shooter::Player
    x::Int8
    y::Int8
end