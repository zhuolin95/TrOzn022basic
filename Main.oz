functor

import
    Input
    System
    Graphics
    AgentManager
    Application
define
    % Documentation on Adjoin and AdjoinAt:
    % http://mozart2.org/mozart-v1/doc-1.4.0/base/record.html#section.records.records

    % Broadcasts a message to all tracked agents that are alive
    proc {Broadcast Tracker Msg}
        {Record.forAll Tracker proc {$ Tracked}
            if Tracked.alive then {Send Tracked.port Msg} end
        end}
    end



    % TODO: Define here any auxiliary functions or procedures you may need
    % (e.g. tile lookups, 180-degree turn verification, victory checks)
    % ...



    fun{Is180Turn Dir1 Dir2}
        case Dir1 of north then
            if Dir2 == south then true 
            else 
                false
            end
        [] south then
            if Dir2 == north then true
            else
                false
            end
        [] east then
            if Dir2 == west then true
            else
                false                 
            end
        [] west then
            if Dir2 == east then true
            else
                false
            end
        end
    end

    fun {NextPos X Y Dir}
        case Dir 
        of north then pos(x:X y:Y-1)
        [] south then pos(x:X y:Y+1)
        [] east then pos(x:X+1 y:Y)
        [] west then pos(x:X-1 y:Y)
        end
    end


    fun {InBounds X Y Ncol Nrow}
        if X >= 0 andthen X < Ncol andthen Y >= 0 andthen Y < Nrow then 
            true
        else
            false
        end
    end
    
    fun {GetTile Grid X Y Ncol Nrow}
        if {InBounds X Y Ncol Nrow} then
            {List.nth Grid (Y*Ncol + X + 1)}
        else
            1
        end
    end

    fun {IsWall Tile}
        if Tile == 1 then 
            true
        else 
            false
        end
    end

    fun {IsTrail Ttrails X Y}
        case Trails of nil then false
        [] T|Rest then
            if T.x == X andthen T.y == Y then
                true
            else
                {IsTrail Rest X Y}
            end
        end
    end

    fun {RemoveTrailwithShield Trails X Y}
        {List.filter Trails fun {$ T} 
            T.x \= X orelse T.y \= Y 
        end}   
    end

    fun {CleanAgentTrail Trails Id GUIPort Agents}
        case Trails of nil then nil
        [] T|Rest then
            if T.id == Id then
                {Send GUIPort dispawnTrail(T.x T.y)}
                {Broadcast Agents trailDispawned(T.x T.y)}
                {CleanAgentTrail Rest Id GUIPort Agents}
            else
                T | {CleanAgentTrail Rest Id GUIPort Agents}
            end
        end
    end

    Stream
    GCPort = {NewPort Stream}
    Grid = {Input.genGrid}
    Ncol = 28
    Nrow = 28
    Tickrate = 200
    GUIPort = {Graphics.spawnGraphics GCPort Tickrate}
    {Send GUIPort buildGrid(Grid)}

    fun{SpawnBots Bots}
        case Bots of nil then nil
        [] bot(Team BotName X Y Dir)|Rest then
            Id
            AgentPort
        in
            {Send GUIPort spawnBot(Team X Y Dir Id)}
            {Wait}
            AgentPort = {AgentManager.spawnBot BotName init(Id Team GCPort Grid)}
            (Id # agent(
                id: Id
                team: Team
                port: AgentPort
                x: X
                y: Y
                dir: Dir
                alive: true
                shield: false
                emp: 0
            )) | {SpawnBots Rest}
        end
    end

    Agents = {List.toRecord agentsRecord {SpawnBots Input.bots}}


    InitState = state(
        gui: GUIPort
        grid: Grid
        ncol: Ncol
        nrow: Nrow
        agents: Agents
        trails: nil
        cores: nil
        scores: record(blue: 0 orange: 0)
        gameOver: false
    )
    % TODO: Complete this concurrent functional agent to handle all the message-passing
    % between the GUI and the Agents according to the TrOzn specifications
    fun {GameController State}
        % Handles changeDir messages sent by a cycle agent
        fun {ChangeDir changeDir(Id Dir)}
            % TODO: Verify the move is legal (no direct 180-degree reverse turn)
        end

        % Handles advancedTo messages sent by the GUI when a cycle reaches a tile
        fun {AdvancedTo advancedTo(Id Team X Y Dir)}
            {System.show log(Id Team X Y Dir)}

            % TODO: Check collision conditions:
            % - Did the cycle hit a wall/obstacle?
            % - Did the cycle hit an active light trail (friendly or enemy)?
            % - If so, eliminate the cycle ({State.gui crashBot(Id)}), award points, and notify agents
            if {IsWall State.grid(X Y)} then
                {State.gui crashBot(Id)}
                {Broadcast State.tracker cycleCrashed(Id Team)}
            end


            % TODO: If the move is valid:
            % - Check if the cycle entered an Energy Core tile and update score
            % - Award step survival points
            % - Register a new light trail segment at (X, Y) and broadcast trailSpawned
            % - Age active trail segments and despawn expired ones ({State.gui dispawnTrail})
            % - Broadcast advancedTo to all agents

            % TODO: Create a NewState record with Adjoin/AdjoinAt function and return it
            {GameController State}
        end

        % Handles coreSpawned messages from the GUI
        fun {CoreSpawned coreSpawned(X Y)}
            {Broadcast State.tracker coreSpawned(X Y)}
            {GameController State}
        end

        % TODO: Add other functions to handle messages here
        % (e.g., coreDispawned, tellTeam, etc.)
        % ...
    in
        % TODO: Complete the interface record and discard unknown messages
        % Every handler function is a field in the interface() record
        fun {$ Msg}
            Dispatch = {Label Msg}
            Interface = interface(
                'changeDir': ChangeDir
                'advancedTo': AdvancedTo
                'coreSpawned': CoreSpawned
                % TODO: Add other message labels here
                % ...
            )
        in
            if {HasFeature Interface Dispatch} then
                {Interface.Dispatch Msg}
            else
                % {System.show log('Unhandled message' Dispatch)}
                {GameController State}
            end
        end
    end

    % Stream message pump: pattern matches Msg | Upcoming
    proc {Handler Msg | Upcoming Instance}
        {Handler Upcoming {Instance Msg}}
    end

    % Launches and coordinates the game
    proc {StartGame}
        Stream
        Port = {NewPort Stream}
        GUI = {Graphics.spawn Port 30}

        Grid = {Input.genGrid}
        {GUI buildGrid(Grid)}

        % TODO: Spawn the cycle agents using AgentManager.spawnBot, assign their unique IDs,
        % and track them in the tracker record:
        % ...

        Instance = {GameController state(
            'gui': GUI
            'grid': Grid
            'blueScore': 0
            'orangeScore': 0
            'tracker': tracker()
        )}
    in
        % TODO: Log the winning team name and the score, then use {Application.exit 0}
        {Handler Stream Instance}
    end

    {StartGame}
end
