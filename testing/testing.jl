include("../main.jl");


porto_city = City("Porto", "Portugal", 41.1579, -8.6291)
lisbon_city = City("Lisbon", "Portugal", 38.7223, -9.1393)

porto_stadium = Stadium(50000, "Dragon Stadium", porto_city)
lisbon_stadium = Stadium(65000, "Eagle Stadium", lisbon_city)

porto = Club(
    "Porto FC",
    AbstractPosition[],
    85,
    porto_city,
    porto_stadium,
    "porto.png",
    ["blue", "white"],
    50_000_000,
    2_000_000
)

lisbon = Club(
    "Lisbon FC",
    AbstractPosition[],
    80,
    lisbon_city,
    lisbon_stadium,
    "lisbon.png",
    ["red", "green"],
    40_000_000,
    1_500_000
)

derby = Match(
    porto =>  formation_4_3_3,
    lisbon => formation_4_3_3,
)

while derby.state.on
    update!(derby)
end