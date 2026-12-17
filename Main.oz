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


    %Check the given direction is a correct input
    fun {IsValidDir Dir}
        Dir == north orelse Dir == south orelse Dir == east orelse Dir == west
    end
    

    % Check 180 degree turn
    fun {Is180Turn Dir1 Dir2}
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
        else
            true
        end
    end


    % Check if the current position is in bound
    fun {InBounds X Y Ncol Nrow}
        if X >= 0 andthen X < Ncol andthen Y >= 0 andthen Y < Nrow then 
            true
        else
            false
        end
    end
    
    % return the current position
    fun {GetTile Grid X Y Ncol Nrow}
        if {InBounds X Y Ncol Nrow} then
            {List.nth Grid (Y*Ncol + X + 1)}
        else
            1
        end
    end

    % check if the current position is Wall
    fun {IsWall Tile}
        if Tile == 1 then 
            true
        else 
            false
        end
    end


    % Check the current position is a trail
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


    % remove trail hit by a bot with shield
    fun {RemoveTrailwithShield Trails X Y}
        {List.filter Trails fun {$ T} 
            T.x \= X orelse T.y \= Y 
        end}   
    end




    % TODO: Complete this concurrent functional agent to handle all the message-passing
    % between the GUI and the Agents according to the TrOzn specifications
    fun {GameController State}
        % Handles changeDir messages sent by a cycle agent
        % TODO: Verify the move is legal (no direct 180-degree reverse turn)
        fun {ChangeDir changeDir(Id Dir)}
            %Check if the given Id exists in tracker's record
            if {HasFeature State.tracker Id} then
                Agent = State.tracker.Id
            in
                if {Not Agent.alive} then
                    {Send Agent.port invalidAction()}
                    {GameController State}
                elseif {Not {IsValidDir Dir}} orelse {Is180Turn Agent.currentDir Dir} then
                    {Send Agent.port invalidAction()}
                    {GameController State}
                else
                    NewAgent = {AdjoinAt Agent 'dir' Dir}
                    NewTracker = {AdjoinAt State.tracker Id NewAgent}
                    NewState = {AdjoinAt State 'tracker' NewTracker}
                in
                    {GameController NewState}
                end
            else
                {GameController State}
            end
        end



        % Handles advancedTo messages sent by the GUI when a cycle reaches a tile
        fun {AdvancedTo advancedTo(Id Team X Y Dir)}
            if {HasFeature State.tracker Id} then
                Agent = State.tracker.Id
            in
                if {Not Agent.alive} then
                    {GameController State}
                else
                    %Remove the trail of the bot eliminate
                    fun {RemoveTrail Trails TargetId CurrentTracker}
                        case Trails of nil then nil
                        [] T|Rest then
                            if T.id == TargetId then
                                {State.gui dispawnTrail(T.x T.y)}
                                {Broadcast CurrentTracker trailDispawned(T.x T.y)}
                                {RemoveTrail Rest TargetId CurrentTracker}
                            else
                                T | {RemoveTrail Rest TargetId CurrentTracker}
                            end
                        end
                    end

                    % the function to handle the case of elimination
                    fun {OverBot CurrentState}
                        NewBlueScore
                        NewOrangeScore
                        NewState  
                        DeadBot = {AdjoinAt Agent 'alive' false}
                        NewTracker = {AdjoinAt CurrentState.tracker Id DeadBot}
                        NewTrails = {RemoveTrail CurrentState.trails Id NewTracker}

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
                        {CurrentState.gui dispawnBot(Id)}

                        {CurrentState.gui updateScore('blue' NewBlueScore)}
                        {CurrentState.gui updateScore('orange' NewOrangeScore)}

                        {Broadcast NewTracker cycleCrashed(Id Team)}
                        {Send Agent.port shutdown()}


                        if {Not BlueAliveList} then
                            {Broadcast NewTracker shutdown()}
                            {System.show log('Orange team wins!' 'Blue': NewBlueScore 'Orange': NewOrangeScore)}
                            {Delay 3000}
                            {Application.exit 0}
                        elseif {Not OrangeAliveList} then
                            {Broadcast NewTracker shutdown()}
                            {System.show log('Blue team wins!' 'Blue': NewBlueScore 'Orange': NewOrangeScore)}
                            {Delay 3000}
                            {Application.exit 0}
                        end 

                        NewState = {Adjoin CurrentState state(
                            'tracker': NewTracker
                            'trails': NewTrails
                            'blueScore': NewBlueScore
                            'orangeScore': NewOrangeScore
                        )}
                        NewState
                    end


                    % calculate the trail's life for each bot
                    fun {ExpireTrail TrailList}
                        case TrailList of nil then nil
                        [] T|Rest then
                            if T.id == Id then
                                NewLife = T.life - 1
                            in
                                if NewLife =< 0 then
                                    {State.gui dispawnTrail(T.x T.y)}
                                    {Broadcast State.tracker trailDispawned(T.x T.y)}
                                    {ExpireTrail Rest}
                                else
                                    {AdjoinAt T 'life' NewLife} | {ExpireTrail Rest}
                                end
                            else
                                T | {ExpireTrail Rest}
                            end 
                        end
                    end
                    % update trail's life into State
                    ActiveTrails = {ExpireTrail State.trails}
                    ActiveTrailsState = {AdjoinAt State 'trails' ActiveTrails}


                    %check if another bot is on the same tile
                    fun {CheckBotsinCollision Tracker CurrentId TargetX TargetY}
                        AllBots = {Record.toList Tracker}
                        OtherBot = {List.filter AllBots fun {$ A}
                            A.alive andthen A.id \= CurrentId andthen A.x == TargetX andthen A.y == TargetY
                        end}
                    in
                        case OtherBot of nil then none
                        [] H|_ then H
                        end
                    end

                    % elimination for condition of two bot in a case
                    fun{CrashBotsInCollision Bot1 Bot2 CurrentState}
                        BotA = {AdjoinAt Bot1 'alive' false}
                        BotB = {AdjoinAt Bot2 'alive' false}

                        TrackerA = {AdjoinAt CurrentState.tracker Bot1.id BotA}
                        TrackerB = {AdjoinAt TrackerA Bot2.id BotB}

                        TrailsA = {RemoveTrail CurrentState.trails Bot1.id TrackerB}
                        TrailsB = {RemoveTrail TrailsA Bot2.id TrackerB}

                        % if both bots are in same team, enemie team will get 1000 score
                        BlueScoreA = if Bot1.team == 'orange' then 500 else 0 end
                        BlueScoreB = if Bot2.team == 'orange' then 500 else 0 end

                        OrangeScoreA = if Bot1.team == 'blue' then 500 else 0 end
                        OrangeScoreB = if Bot1.team == 'blue' then 500 else 0 end

                        NewBlueScore = CurrentState.blueScore + BlueScoreA + BlueScoreB
                        NewOrangeScore = CurrentState.orangeScore + OrangeScoreA + OrangeScoreB

                        AliveList = {Record.toList TrackerB}
                        BlueAlive = {List.some AliveList fun{$ T} T.alive andthen T.team == 'blue' end}
                        OrangeAlive = {List.some AliveList fun{$ T} T.alive andthen T.team == 'orange' end}
                    in
                        {CurrentState.gui crashBot(Bot1.id)}
                        {CurrentState.gui dispawnBot(Bot1.id)}
                        {Broadcast TrackerB cycleCrashed(Bot1.id Bot1.team)}
                        {Send Bot1.port shutdown()}

                        {CurrentState.gui crashBot(Bot2.id)}
                        {CurrentState.gui dispawnBot(Bot2.id)}
                        {Broadcast TrackerB cycleCrashed(Bot2.id Bot2.team)}
                        {Send Bot2.port shutdown()}

                        {CurrentState.gui updateScore('blue' NewBlueScore)}
                        {CurrentState.gui updateScore('orange' NewOrangeScore)}

                        % handle the current game situation after collision
                        if {Not BlueAlive} andthen {Not OrangeAlive}then
                            {Broadcast TrackerB shutdown()}
                            if NewBlueScore > NewOrangeScore then
                                {System.show log('Collision! Blue team wins!' 'Blue': NewBlueScore 'Orange': NewOrangeScore)}
                            else 
                                {System.show log('Collision! Orange team wins!' 'Blue': NewBlueScore 'Orange': NewOrangeScore)}
                            end
                            {Delay 3000}
                            {Application.exit 0}
                        elseif {Not BlueAlive} then
                            {Broadcast TrackerB shutdown()}
                            {System.show log('Orange team wins!' 'Blue': NewBlueScore 'Orange': NewOrangeScore)}
                            {Delay 3000}
                            {Application.exit 0}
                        elseif {Not OrangeAlive} then
                            {Broadcast TrackerB shutdown()}
                            {System.show log('Blue team wins!' 'Blue': NewBlueScore 'Orange': NewOrangeScore)}
                            {Delay 3000}
                            {Application.exit 0}
                        end

                        {Adjoin CurrentState state(
                            'tracker': TrackerB
                            'trails': TrailsB
                            'blueScore': NewBlueScore
                            'orangeScore': NewOrangeScore
                        )}
                    end
                    % Get another bot on the same tile as the current bot (or none)
                    CollisionBots = {CheckBotsinCollision State.tracker Id X Y}
                in
                    % TODO: Check collision conditions:
                    % - Did the cycle hit a wall/obstacle?
                    % - Did the cycle hit an active light trail (friendly or enemy)?
                    % - If so, eliminate the cycle ({State.gui crashBot(Id)}), award points, and notify agents
                    if {IsWall {GetTile State.grid X Y State.ncol State.nrow}} then
                        FinalState = {OverBot ActiveTrailsState}
                    in
                        {GameController FinalState}

                    elseif CollisionBots \= none then
                        FinalState = {CrashBotsInCollision Agent CollisionBots ActiveTrailsState}
                    in
                        {GameController FinalState}

                    elseif {IsTrail ActiveTrails X Y} andthen {Not Agent.shield} then
                        FinalState = {OverBot ActiveTrailsState}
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
                            AgentAfterTrail
                            NewBlueScore
                            NewOrangeScore
                            NewShield
                            EMPActive
                            NewCore

                            % if a Core exists in current tile (X Y)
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

                            GetCore = {HasCore State.cores X Y}
                            NewTrail 
                            FinalTrails
                            FinalAgent
                            TempTracker
                            FinalTracker
                            NewState
                            NextDir
                        in

                            % while hit trail with shield
                            if{IsTrail ActiveTrails X Y} andthen Agent.shield then
                                {State.gui dispawnTrail(X Y)}
                                {Broadcast State.tracker trailDispawned(X Y)}
                                TrailsHitWithShield = {RemoveTrailwithShield ActiveTrails X Y}
                                AgentAfterTrail = {AdjoinAt Agent 'shield' false}
                            else
                                TrailsHitWithShield = ActiveTrails
                                AgentAfterTrail = Agent
                            end

                            % Create a trail for the bot at tile (X, Y)
                            NewTrail = trail(id:Id team:Team x:X y:Y life:Input.trailLifespan)
                            FinalTrails = NewTrail | TrailsHitWithShield


                            
                            if GetCore then
                                {State.gui dispawnCore(X Y)}
                                {Broadcast State.tracker coreDispawned(X Y)}
                                % Remove the collected core from the actual cores list
                                NewCore = {List.filter State.cores fun {$ C} C.x \= X orelse C.y \= Y end}

                                if Team == 'blue' then
                                    NewBlueScore = State.blueScore + 110
                                    NewOrangeScore = State.orangeScore
                                else
                                    NewBlueScore = State.blueScore
                                    NewOrangeScore = State.orangeScore + 110
                                end
                                
                                % or shield or EMP
                                if({OS.rand} mod 2) == 0 then
                                    NewShield = true
                                    EMPActive = false
                                else
                                    NewShield = AgentAfterTrail.shield
                                    EMPActive = true
                                end
                            else
                                NewCore = State.cores
                                NewShield = AgentAfterTrail.shield
                                EMPActive = false

                                if Team == 'blue' then
                                    NewBlueScore = State.blueScore + 10
                                    NewOrangeScore = State.orangeScore
                                else
                                    NewBlueScore = State.blueScore
                                    NewOrangeScore = State.orangeScore + 10
                                end 
                            end

                            %Get next direction and compare with current direction
                            NextDir = if AgentAfterTrail.dir \= Dir andthen {Not {Is180Turn Dir AgentAfterTrail.dir}}then
                                AgentAfterTrail.dir
                            else
                                Dir
                            end

                            FinalAgent = {Adjoin AgentAfterTrail agent(
                                'x': X
                                'y': Y
                                'dir': NextDir
                                'currentDir': Dir
                                'shield': NewShield
                                'isFrozen': false
                            )}
                            TempTracker = {AdjoinAt State.tracker Id FinalAgent}

                            % frozen the enemie team while having EMP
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
                            {Broadcast FinalTracker trailSpawned(Id Team X Y)}
                            if Team == 'blue' then
                                {State.gui updateScore('blue' NewBlueScore)}
                            else
                                {State.gui updateScore('orange' NewOrangeScore)}
                            end
                            {Broadcast FinalTracker advancedTo(Id Team X Y NextDir)}

                            % wait 20ms for receiving nextDir before the next move
                            thread 
                                % freeze = 270ms + 20ms
                                if AgentAfterTrail.isFrozen then
                                    {Delay 290} 
                                else
                                    {Delay 20}
                                end
                                {Send State.port moveAgent(Id)}
                            end
                            {GameController NewState}
                        end
                    end
                end
            else
            {GameController State}
            end
        end



        % TODO: Add other functions to handle messages here
        % (e.g., coreDispawned, tellTeam, etc.)
        % ...

        % Handles coreSpawned messages from the GUI
        fun {CoreSpawned coreSpawned(X Y)}
            NewCores = core(x:X y:Y) | State.cores
            NewState = {AdjoinAt State 'cores' NewCores}
        in
            {Broadcast State.tracker coreSpawned(X Y)}
            {GameController NewState}
        end


        
        fun {TellTeam tellTeam(Id Record)}
            if {HasFeature State.tracker Id} then
                Sender = State.tracker.Id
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

        fun {TimeUp timeUp()}
            {Broadcast State.tracker shutdown()}
            
            if State.blueScore > State.orangeScore then
                {System.show log('Time is up! Blue team wins!' 'Blue': State.blueScore 'Orange': State.orangeScore)}
            elseif State.orangeScore > State.blueScore then
                {System.show log('Time is up! Orange team wins!' 'Blue': State.blueScore 'Orange': State.orangeScore)}
            else
                {System.show log('Time is up! Draw!' 'Blue': State.blueScore 'Orange': State.orangeScore)}
            end

            {Delay 3000}
            {Application.exit 0}
            {GameController State}
        end

        fun {MoveAgent moveAgent(Id)}
            if {HasFeature State.tracker Id} andthen State.tracker.Id.alive then
                {State.gui moveBot(Id State.tracker.Id.dir)}
            end
            {GameController State}
        end

    in
        % TODO: Complete the interface record and discard unknown messages
        % Every handler function is a field in the interface() record
        fun {$ Msg}
            Dispatch = {Label Msg}
            Interface = interface(
                'changeDir': ChangeDir
                'advancedTo': AdvancedTo

                % TODO: Add other message labels here
                % ...
                'moveAgent': MoveAgent
                'coreSpawned': CoreSpawned
                'tellTeam': TellTeam
                'timeUp': TimeUp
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
        
        Ncol = {Float.toInt {Float.sqrt {Int.toFloat {List.length Grid}}}}
        Nrow = {Float.toInt {Float.sqrt {Int.toFloat {List.length Grid}}}}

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
                    currentDir: Dir
                    alive: true
                    shield: false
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
            'gui': GUI
            'grid': Grid
            'port': Port
            'blueScore': 0
            'orangeScore': 0
        )}
    in
        % TODO: Log the winning team name and the score, then use {Application.exit 0}
        thread
            {Delay 90000} 
            {Send Port timeUp()}
         end
        {Handler Stream Instance}
    end

    {StartGame}
end
