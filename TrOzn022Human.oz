functor
import
    QTk at 'x-oz://system/wp/QTk.ozf'
    System
export
    getPort: GetPort
define
    fun {GetPort init(Id Team GCPort _)}
        Stream
        Port = {NewPort Stream}
        CtrlHandle
        Desc = td(
            label(
                text: ("Player " # Id # " (" # Team # ") - Click box below & press Arrows / WASD")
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

        for Target in [Win CtrlHandle] do
            {Target bind(event:"<Up>"    action:proc {$} {System.show key(Id north)} {Send GCPort changeDir(Id north)} end)}
            {Target bind(event:"<Down>"  action:proc {$} {System.show key(Id south)} {Send GCPort changeDir(Id south)} end)}
            {Target bind(event:"<Left>"  action:proc {$} {System.show key(Id west)}  {Send GCPort changeDir(Id west)}  end)}
            {Target bind(event:"<Right>" action:proc {$} {System.show key(Id east)}  {Send GCPort changeDir(Id east)}  end)}

            {Target bind(event:"w" action:proc {$} {System.show key(Id north)} {Send GCPort changeDir(Id north)} end)}
            {Target bind(event:"s" action:proc {$} {System.show key(Id south)} {Send GCPort changeDir(Id south)} end)}
            {Target bind(event:"a" action:proc {$} {System.show key(Id west)}  {Send GCPort changeDir(Id west)}  end)}
            {Target bind(event:"d" action:proc {$} {System.show key(Id east)}  {Send GCPort changeDir(Id east)}  end)}
        end

        thread
            proc {Loop S}
                case S of nil then skip
                [] shutdown()|_ then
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