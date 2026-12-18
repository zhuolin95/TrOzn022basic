functor

import
    MapGenerator at 'extentions/MapGenerator.ozf'
export
    'genGrid': GridGenerator
    'bots': Bots
    'trailLifespan': TrailLifespan
    'coreRespawnTime': CoreRespawnTime
define
    % Lifespan of light trail segments (number of steps before despawning)
    TrailLifespan = 25

    % Respawn cooldown for Energy Cores (in seconds)
    CoreRespawnTime = 10

    % Activer ou non les maps aléatoires
    UseProceduralMap = true

    % Starting bots configuration
    % bot(Team FunctorName SpawnX SpawnY InitialDirection)
    Bots = [
        bot('blue' 'TrOzn022Basic' 3 13 'east')
        bot('blue' 'TrOzn022Basic' 3 14 'east')
        bot('orange' 'TrOzn022Basic' 24 13 'west')
        bot('orange' 'TrOzn022Basic' 24 14 'west')
    ]

    % Default 28x28 Arena Layout:
    % 0 = Walkable grid floor
    % 1 = Indestructible wall / boundary / pillar
    % 2 = Energy Core spawn site
    Map = [
        1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1
        1 0 0 0 0 0 0 0 0 0 0 0 0 1 1 0 0 0 0 0 0 0 0 0 0 0 0 1
        1 0 1 1 1 0 0 1 1 1 1 0 0 1 1 0 0 1 1 1 1 0 0 1 1 1 0 1
        1 0 1 1 1 0 0 1 1 1 1 0 0 1 1 0 0 1 1 1 1 0 0 1 1 1 0 1
        1 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 1
        1 0 1 1 1 0 0 1 0 0 1 1 1 1 1 1 1 1 0 0 1 0 0 1 1 1 0 1
        1 0 0 0 0 0 0 1 0 0 0 0 0 1 1 0 0 0 0 0 1 0 0 0 0 0 0 1
        1 0 1 1 1 0 0 1 1 1 0 0 0 2 2 0 0 0 1 1 1 0 0 1 1 1 0 1
        1 0 1 1 1 0 0 1 1 1 0 0 1 1 1 1 0 0 1 1 1 0 0 1 1 1 0 1
        1 0 0 0 0 0 0 0 0 0 0 0 0 1 1 0 0 0 0 0 0 0 0 0 0 0 0 1
        1 1 1 0 0 1 1 1 1 0 0 0 0 0 0 0 0 0 0 1 1 1 1 0 0 1 1 1
        1 1 1 0 0 1 1 1 1 0 0 1 1 0 0 1 1 0 0 1 1 1 1 0 0 1 1 1
        1 0 0 0 0 0 0 0 0 0 0 1 0 0 0 0 1 0 0 0 0 0 0 0 0 0 0 1
        1 0 0 0 0 0 0 0 0 0 0 1 0 0 0 0 1 0 0 0 0 0 0 0 0 0 0 1
        1 0 0 0 0 0 0 0 0 0 0 1 0 0 0 0 1 0 0 0 0 0 0 0 0 0 0 1
        1 0 0 0 0 0 0 0 0 0 0 1 0 0 0 0 1 0 0 0 0 0 0 0 0 0 0 1
        1 1 1 0 0 1 1 1 1 0 0 1 1 0 0 1 1 0 0 1 1 1 1 0 0 1 1 1
        1 1 1 0 0 1 1 1 1 0 0 0 0 0 0 0 0 0 0 1 1 1 1 0 0 1 1 1
        1 0 0 0 0 0 0 0 0 0 0 0 0 1 1 0 0 0 0 0 0 0 0 0 0 0 0 1
        1 0 1 1 1 0 0 1 1 1 0 0 1 1 1 1 0 0 1 1 1 0 0 1 1 1 0 1
        1 0 1 1 1 0 0 1 1 1 0 0 0 2 2 0 0 0 1 1 1 0 0 1 1 1 0 1
        1 0 0 0 0 0 0 1 0 0 0 0 0 1 1 0 0 0 0 0 1 0 0 0 0 0 0 1
        1 0 1 1 1 0 0 1 0 0 1 1 1 1 1 1 1 1 0 0 1 0 0 1 1 1 0 1
        1 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 1
        1 0 1 1 1 0 0 1 1 1 1 0 0 1 1 0 0 1 1 1 1 0 0 1 1 1 0 1
        1 0 1 1 1 0 0 1 1 1 1 0 0 1 1 0 0 1 1 1 1 0 0 1 1 1 0 1
        1 0 0 0 0 0 0 0 0 0 0 0 0 1 1 0 0 0 0 0 0 0 0 0 0 0 0 1
        1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1
    ]

    % Returns the 28x28 grid
    fun {GridGenerator} 
        if UseProceduralMap then
            {MapGenerator.generate Map} 
        else Map
        end
    end
end

