functor

import
    OS
    Application
    QTk at 'x-oz://system/wp/QTk.ozf'
export
    'spawn': SpawnGraphics
define
    CD = {OS.getCWD}
    FONT = {QTk.newFont font('size': 16 'weight': 'bold')}

    WALL_TILE = {QTk.newImage photo(file: CD # '/ress/wall.png')}
    GROUND_TILE = {QTk.newImage photo(file: CD # '/ress/ground.png')}
    BLUE_TRAIL_TILE = {QTk.newImage photo(file: CD # '/ress/blue_trail.png')}
    ORANGE_TRAIL_TILE = {QTk.newImage photo(file: CD # '/ress/orange_trail.png')}
    CORE_SPRITE = {QTk.newImage photo(file: CD # '/ress/core.png')}
    CRASH_SPRITE = {QTk.newImage photo(file: CD # '/ress/crash.png')}

    BLUE_UP_SPRITE = {QTk.newImage photo(file: CD # '/ress/blue_up.png')}
    BLUE_DOWN_SPRITE = {QTk.newImage photo(file: CD # '/ress/blue_down.png')}
    BLUE_LEFT_SPRITE = {QTk.newImage photo(file: CD # '/ress/blue_left.png')}
    BLUE_RIGHT_SPRITE = {QTk.newImage photo(file: CD # '/ress/blue_right.png')}

    ORANGE_UP_SPRITE = {QTk.newImage photo(file: CD # '/ress/orange_up.png')}
    ORANGE_DOWN_SPRITE = {QTk.newImage photo(file: CD # '/ress/orange_down.png')}
    ORANGE_LEFT_SPRITE = {QTk.newImage photo(file: CD # '/ress/orange_left.png')}
    ORANGE_RIGHT_SPRITE = {QTk.newImage photo(file: CD # '/ress/orange_right.png')}

    fun {GetCycleSprite Team Dir}
        if Team == 'blue' then
            case Dir of 'north' then BLUE_UP_SPRITE
            [] 'south' then BLUE_DOWN_SPRITE
            [] 'west'  then BLUE_LEFT_SPRITE
            else BLUE_RIGHT_SPRITE
            end
        else
            case Dir of 'north' then ORANGE_UP_SPRITE
            [] 'south' then ORANGE_DOWN_SPRITE
            [] 'west'  then ORANGE_LEFT_SPRITE
            else ORANGE_RIGHT_SPRITE
            end
        end
    end

    class GameObject
        attr 'id' 'team' 'sprite' 'x' 'y' 'alive'

        meth init(Id Team Sprite X Y)
            'id' := Id
            'team' := Team
            'sprite' := Sprite
            'x' := X
            'y' := Y
            'alive' := true
        end

        meth getTeam($) @team end
        meth isAlive($) @alive end

        meth render(Buffer)
            {Buffer copy(@sprite 'to': o(@x @y))}
        end

        meth update(GCPort) skip end
    end

    class Cycle from GameObject
        attr 'isMoving' 'moveDir' 'targetX' 'targetY'

        meth init(Id Team X Y Dir)
            Sprite = {GetCycleSprite Team Dir}
        in
            GameObject, init(Id Team Sprite X Y)
            'isMoving' := false
            'moveDir' := Dir
            'targetX' := X
            'targetY' := Y
        end

        meth setTarget(Dir)
            if @alive then
                'isMoving' := true
                'moveDir' := Dir
                'sprite' := {GetCycleSprite @team Dir}
                if Dir == 'north' then
                    'targetY' := @y - 32
                elseif Dir == 'south' then
                    'targetY' := @y + 32
                elseif Dir == 'east' then
                    'targetX' := @x + 32
                elseif Dir == 'west' then
                    'targetX' := @x - 32
                end
            end
        end

        meth crash()
            'alive' := false
            'isMoving' := false
            'sprite' := CRASH_SPRITE
        end

        meth move(GCPort)
            if @moveDir == 'north' then
                'y' := @y - 4
            elseif @moveDir == 'south' then
                'y' := @y + 4
            elseif @moveDir == 'east' then
                'x' := @x + 4
            elseif @moveDir == 'west' then
                'x' := @x - 4
            end

            if @x == @targetX andthen @y == @targetY then
                NewX = @x div 32
                NewY = @y div 32
            in
                'isMoving' := false
                {Send GCPort advancedTo(@id @team NewX NewY @moveDir)}
            end
        end

        meth update(GCPort)
            if @alive andthen @isMoving then
                {self move(GCPort)}
            end
        end
    end

    class Graphics
        attr
            'buffer' 'buffered' 'canvas' 'window'
            'blueScore' 'orangeScore' 'scoreHandle'
            'ids' 'gameObjects'
            'background'
            'running'
            'gcPort'

        meth init(GCPort)
            Width = 896
            Height = 896
        in
            'running' := true
            'gcPort' := GCPort
            'blueScore' := 0
            'orangeScore' := 0

            'buffer' := {QTk.newImage photo('width': Width 'height': Height)}
            'buffered' := {QTk.newImage photo('width': Width 'height': Height)}
            'background' := {QTk.newImage photo('width': Width 'height': Height)}

            'window' := {QTk.build td(
                canvas(
                    'handle': @canvas
                    'width': Width
                    'height': Height
                    'background': 'black'
                )
                button(
                    'text': "Quit TrOzn"
                    'action' : proc {$} {Application.exit 0} end
                )
            )}

            {@canvas create('image' Width div 2 Height div 2 'image': @buffer)}
            {@canvas create('text' Width div 2 16
                            'text': "BLUE: 0   |   ORANGE: 0"
                            'fill': 'white'
                            'font': FONT
                            'handle': @scoreHandle)}
            {@window 'show'}

            'gameObjects' := {Dictionary.new}
            'ids' := 0
        end

        meth isRunning($) @running end

        meth genId($)
            'ids' := @ids + 1
            @ids
        end

        meth buildGrid(Grid)
            Z = {NewCell 0}
        in
            for K in Grid do
                X = @Z mod 28
                Y = @Z div 28
            in
                if K == 0 then
                    {@background copy(GROUND_TILE 'to': o(X * 32 Y * 32))}
                elseif K == 1 then
                    {@background copy(WALL_TILE 'to': o(X * 32 Y * 32))}
                elseif K == 2 then
                    {@background copy(GROUND_TILE 'to': o(X * 32 Y * 32))}
                    {self spawnCore(X Y)}
                end
                Z := @Z + 1
            end
        end

        meth spawnBot(Team X Y Dir $)
            Id = {self genId($)}
            Bot = {New Cycle init(Id Team X * 32 Y * 32 Dir)}
        in
            {Dictionary.put @gameObjects Id Bot}
            {Send @gcPort advancedTo(Id Team X Y Dir)}
            Id
        end

        meth dispawnBot(Id)
            {Dictionary.remove @gameObjects Id}
        end

        meth crashBot(Id)
            Bot = {Dictionary.condGet @gameObjects Id 'null'}
        in
            if Bot \= 'null' then
                {Bot crash()}
            end
        end

        meth moveBot(Id Dir)
            Bot = {Dictionary.condGet @gameObjects Id 'null'}
        in
            if Bot \= 'null' then
                {Bot setTarget(Dir)}
            end
        end

        meth spawnTrail(Id Team X Y)
            TrailTile = if Team == 'blue' then BLUE_TRAIL_TILE else ORANGE_TRAIL_TILE end
        in
            {@background copy(TrailTile 'to': o(X * 32 Y * 32))}
            {Send @gcPort trailSpawned(Id Team X Y)}
        end

        meth dispawnTrail(X Y)
            {@background copy(GROUND_TILE 'to': o(X * 32 Y * 32))}
            {Send @gcPort trailDispawned(X Y)}
        end

        meth spawnCore(X Y)
            {@background copy(CORE_SPRITE 'to': o(X * 32 Y * 32))}
            {Send @gcPort coreSpawned(X Y)}
        end

        meth dispawnCore(X Y)
            {@background copy(GROUND_TILE 'to': o(X * 32 Y * 32))}
            {Send @gcPort coreDispawned(X Y)}
            thread
                {Delay 10000} % 10 seconds respawn
                {self spawnCore(X Y)}
            end
        end

        meth updateScore(Team Score)
            if Team == 'blue' then
                'blueScore' := Score
            else
                'orangeScore' := Score
            end
            {@scoreHandle set('text': "BLUE: " # @blueScore # "   |   ORANGE: " # @orangeScore)}
        end

        meth update()
            GameObjects = {Dictionary.items @gameObjects}
        in
            {@buffered copy(@background 'to': o(0 0))}
            for Gobj in GameObjects do
                {Gobj update(@gcPort)}
                {Gobj render(@buffered)}
            end
            {@buffer copy(@buffered 'to': o(0 0))}
        end
    end

    fun {NewActiveObject Class Init}
        Stream
        Port = {NewPort Stream}
        Instance = {New Class Init}
    in
        thread
            for Msg in Stream do {Instance Msg} end
        end

        proc {$ Msg} {Send Port Msg} end
    end

    fun {SpawnGraphics Port FpsMax}
        Active = {NewActiveObject Graphics init(Port)}
        FrameTime = 1000 div FpsMax

        proc {Ticker}
            if {Active isRunning($)} then
                {Active update()}
                {Delay FrameTime}
                {Ticker}
            end
        end
    in
        thread {Ticker} end
        Active
    end
end

