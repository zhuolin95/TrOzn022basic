functor

import
    System
    TrOzn000Basic
    TrOzn022Basic
    TrOzn022Human
    TrOzn004Basic at 'TrOzn004Basic.ozf'
    TrOzn021Basic at 'TrOzn021Basic.ozf'
export
    'spawnBot': SpawnBot
define
    % Spawns an agent functor and returns its communication Port
    % Init => init(Id Team GCPort Grid)
    fun {SpawnBot BotName Init}
        case BotName 
        of  'TrOzn000Basic' then {TrOzn000Basic.getPort Init}
        []  'TrOzn021Basic' then {TrOzn021Basic.getPort Init}
        []  'TrOzn004Basic' then {TrOzn004Basic.getPort Init}
        []  'TrOzn022Basic' then {TrOzn022Basic.getPort Init}
        []  'TrOzn022Human' then {TrOzn022Human.getPort Init}
        else
            {System.show log('Unknown BotName' BotName)}
            false
        end
    end
end

