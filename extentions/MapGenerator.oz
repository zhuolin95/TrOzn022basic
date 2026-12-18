functor

import
    OS
export
    'generate': Generate
define
    % Variable constante
    Directions = [north south east west]
    Size    = 28                            % taille de la grille
    Half    = Size div 2                    % taille d'un quadrant
    Tries   = 30                            % nombre d'essais pour poser un trait
    MaxStep = 9                             % un trait fait 1 à MaxStep déplacements
    SpawnX = 3                              % position X du spawn
    SpawnY = 13                             % position Y du spawn
    Radius = 2                              % zone protégée autour du spawn

    {OS.srand ({OS.getPID} * 7919 + 13)}

    % Helper => returns a random integer in [0, N-1]
    fun {GetRandInt N} {OS.rand} mod N end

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

    % Donne l'indice dans le tableau (Quadrant) 
    fun {Idx X Y} 
        Y*Half + X 
    end

    % Retourne vrai si (X,Y) est dans la zone protégée
    fun {Protected X Y}
        X >= SpawnX - Radius andthen 
        X =< SpawnX + Radius andthen
        Y >= SpawnY - Radius andthen 
        Y =< SpawnY + Radius
    end

    % Retourne un quadrant avec un bord haut et gauche
    fun {NewQuadrant}
        Q = {Array.new 0 Half*Half-1 0}     % quadrant vide
    in
        for I in 0..Half-1 do
            {Array.put Q {Idx I 0} 1}       % bord du haut
            {Array.put Q {Idx 0 I} 1}       % bord de gauche
        end
        Q
    end

    % Placement des cores dans le quadrant 
    proc {PlaceCores Q}
        local X Y in
            X = 2 + {GetRandInt 9}      
            Y = 2 + {GetRandInt 10}
            % Check si Pos(X,Y) et Pos(X+1,Y) n'est pas un mur ainsi que la proximité du core du spawn
            if {Array.get Q {Idx X Y}} == 0 andthen {Not {Protected X Y}} then
                {Array.put Q {Idx X Y} 2}
            % On recommence si position pas dispo
            else
                {PlaceCores Q}  
            end
        end
    end

    % Check si une position respecte les conditions 
    fun {CanPlace Q X Y}
        Around =   [~1#~1 0#~1 1#~1 
                    ~1#0 0#0 1#0 
                    ~1#1 0#1 1#1]
    in
        X >= 1 andthen X =< 12 andthen Y >= 1 andthen Y =< 12 andthen           % Dans le quadrant 
        {Not {Protected X Y}} andthen                                           % Hors Zone Protégée
        {All Around fun {$ DX#DY} {Array.get Q {Idx X+DX Y+DY}} == 0 end}       % Si rien autour
    end

    % Retourne une liste de cases (pour les obstacles)
    fun {BuildObstacle Q X Y Steps PrevDir Line}
        if Steps == 0 then Line
        else
            Dirs = {Filter Directions fun {$ D} D \= {OppositeDir PrevDir} end} % Pas de demi-tour
            Dir  = {Nth Dirs ({GetRandInt {Length Dirs}} + 1)}                  % Choix aléatoire entre les directions possibles
        in
            case {Deplacement Dir} of d(DX DY) then
                local NewX NewY in
                    NewX = X + DX
                    NewY = Y + DY
                    if {CanPlace Q NewX NewY} then
                        {BuildObstacle Q NewX NewY Steps-1 Dir {Append Line [NewX#NewY]}}
                    else
                        Line
                    end
                end
            end
        end
    end

    % Essaie de poser plusieurs traits aléatoires
    proc {PlaceObstacles Q}
        for I in 1..Tries do
            local X Y in
                % Entre X et Y entre 2 et 12
                X = 2 + {GetRandInt 11}
                Y = 2 + {GetRandInt 11}
                % Check si placable sinon next loop
                if {CanPlace Q X Y} then
                    local Line in
                        Line = {BuildObstacle Q X Y 1+{GetRandInt MaxStep} none [X#Y]}
                        % Mets l'obstacle dans le quadrant
                        {ForAll Line proc {$ C#D} {Array.put Q {Idx C D} 1} end}
                    end
                end
            end
        end
    end

    % Reflète une coordonnée de la grille complète vers le quadrant
    fun {Mirror V}
        if V < Half then V 
        else Size-1-V 
        end
    end

    % Construit la grille complète
    fun {Assemble Q}
        {Map {List.number 0 Size*Size-1 1}
            fun {$ I}
                {Array.get Q {Idx   {Mirror I mod Size}         % Colonne
                                    {Mirror I div Size}}}       % Ligne
            end}
    end

    % Génération de la grille
    fun {Generate _}
        Q = {NewQuadrant}
    in
        {PlaceCores Q}
        {PlaceObstacles Q}
        {Assemble Q}
    end
end
