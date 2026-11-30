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
        % TODO
    end

    % TODO: Complete this concurrent functional agent for TrOzn
    fun {Agent State}
        % Called when a cycle advances on the Grid
        fun {AdvancedTo advancedTo(Id Team X Y Dir)}
            if Id == State.id then
                % It is our turn to choose our next heading!
                % TODO: Replace this random choice with your own navigation strategy
                Opposite = {OppositeDir Dir}
                PossibleMoves = {Filter Directions fun {$ D} D \= Opposite end}
                ChosenDir = {Nth PossibleMoves ({GetRandInt 3} + 1)}
            in
                {Send State.gcport changeDir(State.id ChosenDir)}
                {Agent {AdjoinAt State 'x' X}}
            else
                % Another cycle advanced; update your world model if needed
                {Agent State}
            end
        end

        % Called when a light trail segment appears on the Grid
        fun {TrailSpawned trailSpawned(Id Team X Y)}
            % TODO: Track trail locations in your local state
            {Agent State}
        end

        % Called when a light trail segment expires
        fun {TrailDispawned trailDispawned(X Y)}
            % TODO: Remove trail from your local state
            {Agent State}
        end

        % Called when an Energy Core spawns
        fun {CoreSpawned coreSpawned(X Y)}
            % TODO: Track active cores for tactical targeting
            {Agent State}
        end

        % Called when an Energy Core is gathered
        fun {CoreDispawned coreDispawned(X Y)}
            {Agent State}
        end

        % Called when a cycle crashes
        fun {CycleCrashed cycleCrashed(Id Team)}
            {Agent State}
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
            'grid': Grid
            'x': 0
            'y': 0
        )
        Instance = {Agent InitialState}
    in
        thread {Handler Stream Instance} end
        Port
    end
end

