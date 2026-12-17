
"""
    function weighted_pick(items::AbstractVector, weights::AbstractVector{<:Real})
    

Weighted pick of items based on the absolute values of weights. Both lists must have the same size

# Arguments
- `items`: Options to pick from
- `weights`: Probability of each

# Returns
item[n], n ∈ [1:length(items)]
"""
function weighted_pick(items::AbstractVector, weights::AbstractVector{<:Real})
    length(items) == length(weights) || throw(ArgumentError("items and weights must have the same number of items!"))

    total = sum(abs, weights)
    r = rand() * total
    for (i, w) in zip(items, weights)
        r -= w
        r <= 0 && return i
    end
    # very rarely called
    return last(items)
end

"""
    function weighted_pick(options::AbstractVector{Pair{Candidate, Weight}}) where {Candidate<:Any, Weight<:Real}
    

Weighted pick of candidates based on the absolute values of weights. 

# Arguments
- `options`: Abstract vector of pairs, in the format option => weight.

# Returns
item[n], n ∈ [1:length(items)]
"""
function weighted_pick(options::AbstractVector{Pair{Candidate, Weight}}) where {Candidate<:Any, Weight<:Real}
    # uses absolute values, so negative weights are ok
    total = sum(abs, last.(options))
    r = rand() * total
    for (i, w) in options
        r -= w
        r <= 0 && return i
    end
    return last(first.(options))
end