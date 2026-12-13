functor

import
    OS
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

    fun {IsTrail Trails X Y}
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
                {GUIPort dispawnTrail(T.x T.y)}
                {Broadcast Agents trailDispawned(T.x T.y)}
                {CleanAgentTrail Rest Id GUIPort Agents}
            else
                T | {CleanAgentTrail Rest Id GUIPort Agents}
            end
        end
    end

    Ncol = 28
    Nrow = 28
    % TODO: Complete this concurrent functional agent to handle all the message-passing
    % between the GUI and the Agents according to the TrOzn specifications
    fun {GameController State}
        % Handles changeDir messages sent by a cycle agent
        % TODO: Verify the move is legal (no direct 180-degree reverse turn)
        fun {ChangeDir changeDir(Id Dir)}
            if {HasFeature State.tracker Id} then
                Agent = {Record.get State.tracker Id}
            in
                if not Agent.alive then
                    {Send Agent.port invalidAction()}
                    {GameController State}
                elseif {Is180Turn Agent.dir Dir} then
                    {Send Agent.port invalidAction()}
                    if Agent.isFrozen then
                        NewAgent = {AdjoinAt Agent 'isFrozen' false}
                        NewTracker = {AdjoinAt State.tracker Id NewAgent}
                    in
                        thread
                            {Delay 270}
                            {Send Agent.port advancedTo(Id Agent.team Agent.x Agent.y Agent.dir)}
                        end
                        {GameController {AdjoinAt State 'tracker' NewTracker}}
                    else
                        {State.gui moveBot(Id Agent.dir)}
                        {GameController State}
                    end
                else
                    if Agent.isFrozen then
                        NewAgent = {Adjoin Agent agent('dir': Dir 'isFrozen': false)}
                        NewTracker = {AdjoinAt State.tracker Id NewAgent}
                    in
                        thread
                            {Delay 270}
                            {Send Agent.port advancedTo(Id Agent.team Agent.x Agent.y Dir)}
                        end
                        {GameController {AdjoinAt State 'tracker' NewTracker}}
                    else
                        NewAgent = {AdjoinAt Agent 'dir' Dir}
                        NewTracker = {AdjoinAt State.tracker Id NewAgent}
                    in
                        {State.gui moveBot(Id Dir)}
                        {GameController {AdjoinAt State 'tracker' NewTracker}}
                    end
                end
            else
                {GameController State}
            end
        end



        % Handles advancedTo messages sent by the GUI when a cycle reaches a tile
        fun {AdvancedTo advancedTo(Id Team X Y Dir)}
            {System.show log(Id Team X Y Dir)}
            if {HasFeature State.tracker Id} then
                Agent = {Record.get State.tracker Id}
            in
                if not Agent.alive then
                    {GameController State}
                else
                % here we define the support function to handle the case of elimination

                    %Remove the trail
                    fun {RemoveTrail Trails Id CurrentTracker}
                        case Trails of nil then nil
                        [] T|Rest then
                            if T.id == Id then
                                {State.gui dispawnTrail(T.x T.y)}
                                {Broadcast CurrentTracker trailDispawned(T.x T.y)}
                                {RemoveTrail Rest Id CurrentTracker}
                            else
                                T | {RemoveTrail Rest Id CurrentTracker}
                            end
                        end
                    end

                    % Remove the bot 
                    fun {OverBot CurrentState}
                        NewBlueScore
                        NewOrangeScore
                        AgentHitWithShield = {AdjoinAt Agent 'alive' false}
                        NewTracker = {AdjoinAt CurrentState.tracker Id AgentHitWithShield}
                        TrailsHitWithShield = {RemoveTrail CurrentState.trails Id NewTracker}
                        NewState  
                        AliveList = {Record.toList NewTracker}
                        BlueAliveList = {List.some AliveList fun {$ T} T.alive andthen T.team == 'blue' end}
                        OrangeAliveList = {List.some AliveList fun {$ T} T.alive andthen T.team == 'orange' end}                 
                    in
                        if Team == 'blue' then
                            NewBlueScore = CurrentState.blueScore
                            NewOrangeScore = CurrentState.orangeScore + 500
                        else
                            NewBlueScore = CurrentState.blueScore + 500
                            NewOrangeScore = CurrentState.orangeScore
                        end
                        {CurrentState.gui crashBot(Id)}
                        {CurrentState.gui updateScore('blue' NewBlueScore)}
                        {CurrentState.gui updateScore('orange' NewOrangeScore)}

                        {Broadcast NewTracker cycleCrashed(Id Team)}
                        {Send Agent.port shutdown()}


                        if not BlueAliveList then
                            {System.show log('Orange team wins!' 'Blue': NewBlueScore 'Orange': NewOrangeScore)}
                            {Delay 1000}
                            {Application.exit 0}
                        elseif not OrangeAliveList then
                            {System.show log('Blue team wins!' 'Blue': NewBlueScore 'Orange': NewOrangeScore)}
                            {Delay 1000}
                            {Application.exit 0}
                        end 

                        NewState = {Adjoin CurrentState state(
                            'tracker': NewTracker
                            'trails': TrailsHitWithShield
                            'blueScore': NewBlueScore
                            'orangeScore': NewOrangeScore
                        )}
                        NewState
                    end
                in
            % TODO: Check collision conditions:
            % - Did the cycle hit a wall/obstacle?
            % - Did the cycle hit an active light trail (friendly or enemy)?
            % - If so, eliminate the cycle ({State.gui crashBot(Id)}), award points, and notify agents
                    if {IsWall {GetTile State.grid X Y Ncol Nrow}} then
                        FinalState = {OverBot State}
                    in
                        {GameController FinalState}
                    elseif {IsTrail State.trails X Y} andthen (not Agent.shield) then
                        FinalState = {OverBot State}
                        in
                            {GameController FinalState}
                    else
            % TODO: If the move is valid:
            % - Check if the cycle entered an Energy Core tile and update score
            % - Award step survival points
            % - Register a new light trail segment at (X, Y) and broadcast trailSpawned
            % - Age active trail segments and despawn expired ones ({State.gui dispawnTrail})
            % - Broadcast advancedTo to all agents

                        local
                            TrailsHitWithShield
                            AgentHitWithShield
                            NewBlueScore
                            NewOrangeScore
                            NewShield
                            EMPActive
                            NewCore

                            fun {HasCore Cores X Y}
                                case Cores of nil then false
                                [] C|Rest then
                                    if C.x == X andthen C.y == Y then
                                        true
                                    else
                                        {HasCore Rest X Y}
                                    end
                                end
                            end
                            fun {ExpireTrail TrailList}
                                case TrailList of nil then nil
                                [] T|Rest then
                                    NewLife = T.life - 1
                                in
                                    if NewLife =< 0 then
                                        {State.gui dispawnTrail(T.x T.y)}
                                        {ExpireTrail Rest}
                                    else
                                        {AdjoinAt T 'life' NewLife} | {ExpireTrail Rest}
                                    end
                                end
                            end

                            GetCore = {HasCore State.cores X Y}
                            ExpiredTrails
                            NewTrail 
                            FinalTrails
                            FinalAgent
                            TempTracker
                            FinalTracker
                            NewState
                        in

                            if{IsTrail State.trails X Y} andthen Agent.shield then
                                {State.gui dispawnTrail(X Y)}
                                TrailsHitWithShield = {RemoveTrailwithShield State.trails X Y}
                                AgentHitWithShield = {AdjoinAt Agent 'shield' false}
                            else
                                TrailsHitWithShield = State.trails
                                AgentHitWithShield = Agent
                            end

                            ExpiredTrails = {ExpireTrail TrailsHitWithShield}
                            NewTrail = trail(id:Id team:Team x:X y:Y life:Input.trailLifespan)
                            FinalTrails = NewTrail | ExpiredTrails

                            if GetCore then
                                {State.gui dispawnCore(X Y)}
                                NewCore = {List.filter State.cores fun {$ C} C.x \= X orelse C.y \= Y end}

                                if Team == 'blue' then
                                    NewBlueScore = State.blueScore + 100
                                    NewOrangeScore = State.orangeScore
                                else
                                    NewBlueScore = State.blueScore
                                    NewOrangeScore = State.orangeScore + 100
                                end
                                
                                if({OS.rand} mod 2) == 0 then
                                    NewShield = true
                                    EMPActive = false
                                else
                                    NewShield = AgentHitWithShield.shield
                                    EMPActive = true
                                end
                            else
                                NewCore = State.cores
                                NewShield = AgentHitWithShield.shield
                                EMPActive = false

                                if Team == 'blue' then
                                    NewBlueScore = State.blueScore + 10
                                    NewOrangeScore = State.orangeScore
                                else
                                    NewBlueScore = State.blueScore
                                    NewOrangeScore = State.orangeScore + 10
                                end 
                            end
                            FinalAgent = {Adjoin AgentHitWithShield agent(
                                'x': X
                                'y': Y
                                'dir': Dir
                                'shield': NewShield
                            )}
                            TempTracker = {AdjoinAt State.tracker Id FinalAgent}

                             if EMPActive then
                                FinalTracker = {Record.map TempTracker fun {$ T}
                                    if T.alive andthen T.team \= Team then
                                        {AdjoinAt T 'isFrozen' true}
                                    else
                                        T
                                    end
                                end}
                            else
                                FinalTracker = TempTracker
                            end
                        % TODO: Create a NewState record with Adjoin/AdjoinAt function and return it

                            NewState = {Adjoin State state(
                                'tracker': FinalTracker
                                'trails': FinalTrails
                                'cores': NewCore
                                'blueScore': NewBlueScore
                                'orangeScore': NewOrangeScore
                            )}
                            {State.gui spawnTrail(Id Team X Y)}
                            if Team == 'blue' then
                                {State.gui updateScore('blue' NewBlueScore)}
                            else
                                {State.gui updateScore('orange' NewOrangeScore)}
                            end
                            {Broadcast FinalTracker advancedTo(Id Team X Y Dir)}
                            {GameController NewState}
                        end
                    end
                end
            else
            {GameController State}
            end
        end

        % Handles coreSpawned messages from the GUI
        fun {CoreSpawned coreSpawned(X Y)}
            NewCores = core(x:X y:Y) | State.cores
            NewState = {AdjoinAt State 'cores' NewCores}
        in
            {Broadcast State.tracker coreSpawned(X Y)}
            {GameController NewState}
        end

        fun {CoreDispawned coreDispawned(X Y)}
            NewCores = {List.filter State.cores fun {$ C}
                C.x \= X orelse C.y \= Y
            end}
            NewState = {AdjoinAt State 'cores' NewCores}
        in
            {Broadcast State.tracker coreDispawned(X Y)}
            {GameController NewState}
        end

        fun {TellTeam tellTeam(Id Record)}
            if {HasFeature State.tracker Id} then
                Sender = {Record.get State.tracker Id}
            in
                if Sender.alive then
                    {Record.forAll State.tracker proc {$ Tracked}
                        if Tracked.alive andthen Tracked.team == Sender.team andthen Tracked.id \= Id then
                            {Send Tracked.port tellTeam(Id Record)}
                        end
                    end}
                end
            end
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
                'coreDispawned': CoreDispawned
                'tellTeam': TellTeam
                'trailSpawned': fun {$ trailSpawned(Id Team X Y)}
                    {Broadcast State.tracker trailSpawned(Id Team X Y)}
                    {GameController State}
                end
                'trailDispawned': fun {$ trailDispawned(X Y)}
                    {Broadcast State.tracker trailDispawned(X Y)}
                    {GameController State}
                end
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
        fun{SpawnBots Bots}
            case Bots of nil then nil
            [] bot(Team BotName X Y Dir)|Rest then
                Id
                AgentPort
            in
                {GUI spawnBot(Team X Y Dir Id)}
                {Wait Id}
                AgentPort = {AgentManager.spawnBot BotName init(Id Team Port Grid)}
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
                    isFrozen: false
                )) | {SpawnBots Rest}
            end
        end

        Tracker = {List.toRecord trackerRecord {SpawnBots Input.bots}}

        Instance = {GameController state(
            'ncol': Ncol
            'nrow': Nrow
            'tracker': Tracker
            'trails': nil
            'cores': nil
            'frozenTeam': 'none'
            'gui': GUI
            'grid': Grid
            'blueScore': 0
            'orangeScore': 0
        )}
    in
        % TODO: Log the winning team name and the score, then use {Application.exit 0}
        {Handler Stream Instance}
    end

    {StartGame}
end
