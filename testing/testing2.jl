include("match.jl")

# City and stadium

city = City(
    "Manchester",
    "England",
    53.4808,
    -2.2426
)

stadium = Stadium(
    75000,
    "Test Stadium",
    city
)


# Test squad

squad = Player[
    # Goalkeeper
    Player{Keeper}(
        "Alisson", 1, 85, centered, 95, 90, 32
    ),

    # Defenders
    Player{Defender}(
        "Robertson", 26, 85, left, 80, 85, 30
    ),
    Player{Defender}(
        "Van Dijk", 4, 80, right, 90, 95, 33
    ),
    Player{Defender}(
        "Dias", 3, 78, right, 85, 92, 27
    ),
    Player{Defender}(
        "Araujo", 2, 88, centered, 82, 90, 25
    ),

    # Midfielders
    Player{Midfielder}(
        "De Bruyne", 17, 80, right, 98, 75, 33
    ),
    Player{Midfielder}(
        "Rodri", 16, 75, right, 95, 90, 28
    ),
    Player{Midfielder}(
        "Bellingham", 5, 90, centered, 92, 85, 21
    ),
    Player{Midfielder}(
        "Pedri", 8, 82, left, 90, 70, 22
    ),

    # Attackers
    Player{Attacker}(
        "Salah", 11, 95, left, 95, 75, 32
    ),
    Player{Attacker}(
        "Haaland", 9, 98, left, 95, 90, 24
    ),
    Player{Attacker}(
        "Mbappe", 7, 99, centered, 97, 80, 26
    ),
    Player{Attacker}(
        "Saka", 10, 92, left, 90, 75, 23
    )
]


club = Club(
    "Manchester Test FC",
    squad,
    85,
    city,
    stadium,
    "test.png",
    ["red", "white"],
    100_000_000,
    5_000_000
)

Starting_XI(club, PositionSlot[
    PositionSlot(Keeper, centered),

    PositionSlot(Defender, left),
    PositionSlot(Defender, left),
    PositionSlot(Defender, right),
    PositionSlot(Defender, right),
    
    PositionSlot(Defender, left),
    PositionSlot(Defender, centered),
    PositionSlot(Defender, right),

    PositionSlot(Defender, left),
    PositionSlot(Defender, centered),
    PositionSlot(Attacker, right),
])
