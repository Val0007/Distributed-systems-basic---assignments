-module(vector).
-export([zero/0,inc/2,merge/2]).

zero() -> [].
inc(Name,Clock) ->  
    case lists:keyfind(Name, 1, Clock) of
        {_,Ti} -> 
        lists:keyreplace(Name, 1, Clock, {Name,Ti+1});
        false ->                    
             NewClock = [{Name, 1}|Clock],
             NewClock
    end.




% {john,7}
% [{john,5}]
merge(Vector, Clock) ->
    case Vector of
        [] -> Clock;
        [{Name, Tj}|Rest] ->
            case lists:keyfind(Name, 1, Clock) of
                {_, Ti} ->
                    if Tj > Ti ->
                        NewClock = lists:keyreplace(Name, 1, Clock, {Name, Tj}),
                        merge(Rest, NewClock);
                       true -> 
                        merge(Rest, Clock)
                    end;
                false ->
                    % Name not found in Clock
                    NewClock = [{Name, Tj}|Clock],
                    merge(Rest, NewClock)
            end
    end.
