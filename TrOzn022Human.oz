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
        CtrlHandle
        Desc = td(
            label(
                text: ("Player " # Id # " (" # Team # ") - Click box below & press Arrows")
                bg: white
                padx: 10
                pady: 10
            )
            entry(
                'handle': CtrlHandle
                width: 30
                bg: lightyellow
            )
        )
        Win = {QTk.build Desc}
    in
        {Win show}

        % bind up/down/left/right flech 
        for Target in [Win CtrlHandle] do
            {Target bind(event:"<Up>"    action:proc {$} if @Alive then {Send GCPort changeDir(Id north)} end)}
            {Target bind(event:"<Down>"  action:proc {$} if @Alive then {Send GCPort changeDir(Id south)} end)}
            {Target bind(event:"<Left>"  action:proc {$} if @Alive then {Send GCPort changeDir(Id west)}  end)}
            {Target bind(event:"<Right>" action:proc {$} if @Alive then {Send GCPort changeDir(Id east)}  end)}
        end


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