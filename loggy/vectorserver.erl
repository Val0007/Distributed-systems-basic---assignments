-module(vectorserver).
-export([clock/1,update/3,safe/2]).



clock(_) ->
    [].

% ONLY update the sender's clock , we dont care about what it has seen
update(From,Vector, Clock) -> 
    {_,Time} = lists:keyfind(From,1,Vector),
    case lists:keyfind(From, 1, Clock) of
                {From, _} ->
                    NewClock = lists:keyreplace(From, 1, Clock, {From, Time}),
                    NewClock;
                false ->
                    NewClock = [{From, Time}|Clock],
                    NewClock
    end.

% If nodes time is greater than time then it is safe to print
safe(Vector,Clock) ->
    Safe = lists:foldl(fun({Name,Tj},Acc) -> 
         case lists:keyfind(Name, 1, Clock) of
            {_,Ti} ->
                if Ti >= Tj -> Acc;
                true -> Acc + 1
                end;
            false -> Acc + 1
        end
        end,0, Vector),
    if Safe  > 0 -> false;
        true -> true
    end.