functor
import
    QTk at 'x-oz://system/wp/QTk.ozf'
    System
export
    getPort: GetPort
define
    % Define a zone to activate keyboard input by clicking with the mouse
    fun {GetPort init(Id Team GCPort _)}
        Stream
        Port = {NewPort Stream}
        Alive = {NewCell true}
        Desc = td(
            label(
                text: ("Player " # Id # " (" # Team # ") - Control your bot with w a s d ")
                bg: white
                fg: black
                padx: 15
                pady: 15
            )
        )
        Win = {QTk.build Desc}
    in
        {Win set(geometry: geometry(x:300 y:950))}
        {Win show}

        % bind up/down/left/right flech 
        {Win bind(event:"w"    action:proc {$} if @Alive then {Send GCPort changeDir(Id north)} end end)}
        {Win bind(event:"s"  action:proc {$} if @Alive then {Send GCPort changeDir(Id south)} end end)}
        {Win bind(event:"a"  action:proc {$} if @Alive then {Send GCPort changeDir(Id west)}  end end)}
        {Win bind(event:"d" action:proc {$} if @Alive then {Send GCPort changeDir(Id east)}  end end)}
        
        % Continuously check if the game has finished or an invalid action occurred
        thread
            proc {Loop S}
                case S of nil then skip
                [] cycleCrashed(CId _)|Rest then
                    if CId == Id then
                        Alive := false
                    end
                    {Loop Rest}
                [] shutdown()|_ then
                    {Assign Alive false}
                    {Win close}
                [] invalidAction()|Rest then
                    {System.show info('Illegal 180-degree turn ignored')}
                    {Loop Rest}
                [] _|Rest then
                    {Loop Rest}
                end
            end
        in
            {Loop Stream}
        end
        Port
    end
end