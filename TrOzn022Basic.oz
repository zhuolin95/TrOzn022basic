functor

import
    OS
    System
export
    'getPort': SpawnAgent
define
    % Feel free to modify and expand this template to build your TrOzn agents!

    % Helper => returns a random integer in [0, N-1]
    fun {GetRandInt N} {OS.rand} mod N end

    % Available cardinal directions
    Directions = [north south east west]

    % Returns the opposite direction (to prevent illegal 180-degree turns)
    fun {OppositeDir Dir}
        case Dir
        of north then south
        [] south then north
        [] east then west 
        [] west then east
        else Dir
        end
    end

    % Retourne le déplacement sur la grille
    fun {Deplacement Dir}
        case Dir
        of north then d(0 ~1)
        [] south then d(0 1)
        [] east  then d(1 0)
        [] west  then d(~1 0)
        else d(0 0)
        end
    end

    % Distance entre 2 points
    fun {Dist X1 Y1 X2 Y2} {Abs (X1 - X2)} + {Abs (Y1 - Y2)} end

    % Check les autres cycles
    fun {OtherCycles State}
        {Filter State.cycles fun {$ C} C.alive andthen C.id \= State.id end}
    end

    % Prochaine case (déjà engagée par le GC) de chaque autre cycle
    fun {OtherNextCells State}
        {Map {OtherCycles State}
         fun {$ C}
             Dep = {Deplacement C.dir}
         in
             pos(x:(C.x + Dep.1) y:(C.y + Dep.2))
         end}
    end

    % Check si une case est libre (Pas mur, trainée)
    fun {IsFree State NextEn X Y}
        if X < 0 orelse X >= State.width orelse
           Y < 0 orelse Y >= State.height then
            false
        else
            I = Y * State.width + X + 1
        in
            if State.grid.I == 1 then
                false
            elseif {List.some State.trails fun {$ T} T.x == X andthen T.y == Y end} then 
                false
            elseif {List.some NextEn fun {$ P} P.x == X andthen P.y == Y end} then
                false
            else
                true
            end
        end
    end
    
    fun {Decide State}
        % Position
        Dep = {Deplacement State.dir}
        PosX = State.x + Dep.1
        PosY = State.y + Dep.2

        % Position prochaine des autres 
        NextEn = {OtherNextCells State}
        % Position actuelle des autres
        En = {Map {OtherCycles State} fun {$ C} pos(x:C.x y:C.y) end}

        % Pas de demi-tour 
        Opposite1 = {OppositeDir State.dir}
        Opposite2 = {OppositeDir State.prev}
        PossibleMoves = {Filter Directions fun {$ D} D \= Opposite1 andthen D \= Opposite2 end}

        % Distance du core le plus proche 
        fun {CoreDist X Y}
            {FoldL State.cores fun {$ Best C} {Min Best {Dist X Y C.x C.y}} end 999}
        end

        % Donne le nombre de sorties possible depuis une case
        fun {Exits X Y D}
            {Length {Filter Directions
                     fun {$ Dir}
                         Dep = {Deplacement Dir}
                     in
                         Dir \= {OppositeDir D} andthen Dir \= {OppositeDir State.dir}
                         andthen {IsFree State NextEn (X + Dep.1) (Y + Dep.2)}
                     end}}
        end

        % Attribution d'un score pour un mouvement 
        fun {Score D}
            Dep = {Deplacement D}
            X = PosX + Dep.1
            Y = PosY + Dep.2
        in
            % Gros malus si rien libre
            if {Not {IsFree State NextEn X Y}} then ~9999
            else
                N = {Exits X Y D}
                % Malus si loin d'un ennemi
                Danger = if {List.some En fun {$ P} {Dist X Y P.x P.y} =< 2 end} then ~30 else 0 end
                % Bonus si on se rapproche d'un core
                CoreBonus = {Max 0 (24 - 3 * {CoreDist X Y})}
            in
                % Malus si pas de sortie
                if N == 0 then ~500
                else 10 * N + CoreBonus + Danger + {GetRandInt 4} end
            end
        end

        % Meilleur direction en sortie
        fun {Best Dirs BDir BScore}
            case Dirs
            of nil then BDir
            [] Dir|Rd then
                S = {Score Dir}
            in
                if S > BScore then {Best Rd Dir S} 
                else {Best Rd BDir BScore} 
                end
            end
        end
    in
        case PossibleMoves
        of nil then State.dir
        else {Best PossibleMoves State.dir ~99999}
        end
    end

    % Remplace/ajoute un cycle dans la liste des cycles connus
    fun {SetCycle Cs Id Team X Y Dir Alive}
        cyc(id:Id team:Team x:X y:Y dir:Dir alive:Alive)
        | {Filter Cs fun {$ C} C.id \= Id end}
    end

    % TODO: Complete this concurrent functional agent for TrOzn
    fun {Agent State}

        % Called when a cycle advances on the Grid
        fun {AdvancedTo advancedTo(Id Team X Y Dir)}
            S1 = {AdjoinAt State 'cycles' {SetCycle State.cycles Id Team X Y Dir true}}
        in
            if Id == State.id then
                S2 = {Adjoin S1 state(x:X y:Y dir:Dir prev:State.dir)}
                Choice = try {Decide S2} catch E then Dir end
            in
                {Send State.gcport changeDir(State.id Choice)}
                {Agent S2}
            else
                {Agent S1}
            end
        end

        % Called when a light trail segment appears on the Grid
        fun {TrailSpawned trailSpawned(Id Team X Y)}
            % TODO: Track trail locations in your local state
                if {List.some State.trails fun {$ T} T.x == X andthen T.y == Y end} then
                    {Agent State}
                else
                    {Agent {AdjoinAt State 'trails' trail(x:X y:Y) | State.trails}}
                end
        end

        % Called when a light trail segment expires
        fun {TrailDispawned trailDispawned(X Y)}
            % TODO: Remove trail from your local state
            {Agent {AdjoinAt State 'trails' {Filter State.trails fun {$ T} T.x \= X orelse T.y \= Y end}}}
        end

        % Called when an Energy Core spawns
        fun {CoreSpawned coreSpawned(X Y)}
            % TODO: Track active cores for tactical targeting
            if {List.some State.cores fun {$ C} C.x == X andthen C.y == Y end} then
                {Agent State}
            else
                {Agent {AdjoinAt State 'cores' core(x:X y:Y) | State.cores}}
            end
        end

        % Called when an Energy Core is gathered
        fun {CoreDispawned coreDispawned(X Y)}
            {Agent {AdjoinAt State 'cores'
                    {Filter State.cores fun {$ C} C.x \= X orelse C.y \= Y end}}}
        end

        % Called when a cycle crashes
        fun {CycleCrashed cycleCrashed(Id Team)}
            {Agent {AdjoinAt State 'cycles'
                    {Map State.cycles
                     fun {$ C} if C.id == Id then {AdjoinAt C 'alive' false} else C end end}}}
        end

        % Called when your teammate sends a message via tellTeam
        fun {TellTeam tellTeam(Id Payload)}
            % TODO: Process coordination message from teammate
            {Agent State}
        end

        % Called if an attempted action was invalid
        fun {InvalidAction invalidAction()}
            {System.show log('Received invalidAction')}
            {Agent State}
        end
    in
        % Interface dispatcher mapping message labels to handler functions
        fun {$ Msg}
            Dispatch = {Label Msg}
            Interface = interface(
                'advancedTo': AdvancedTo
                'trailSpawned': TrailSpawned
                'trailDispawned': TrailDispawned
                'coreSpawned': CoreSpawned
                'coreDispawned': CoreDispawned
                'cycleCrashed': CycleCrashed
                'tellTeam': TellTeam
                'invalidAction': InvalidAction
            )
        in
            if {HasFeature Interface Dispatch} then
                {Interface.Dispatch Msg}
            else
                % Ignore unknown messages
                {Agent State}
            end
        end
    end

    % Stream message pump: terminates cleanly upon receiving shutdown()
    proc {Handler Msg | Upcoming Instance}
        if Msg \= shutdown() then
            {Handler Upcoming {Instance Msg}}
        end
    end

    % Entry point to instantiate a Light Cycle agent
    fun {SpawnAgent init(Id Team GCPort Grid)}
        Stream
        Port = {NewPort Stream}

        InitialState = state(
            'id': Id
            'team': Team
            'gcport': GCPort
            'grid': {List.toTuple grid Grid}
            'x': 0
            'y': 0
            'width': {Float.toInt {Float.sqrt {Int.toFloat {Length Grid}}}}
            'height': {Float.toInt {Float.sqrt {Int.toFloat {Length Grid}}}}
            'dir': none
            'prev': none
            'cycles': nil
            'trails': nil
            'cores': nil
        )
        Instance = {Agent InitialState}
    in
        thread {Handler Stream Instance} end
        Port
    end
end

