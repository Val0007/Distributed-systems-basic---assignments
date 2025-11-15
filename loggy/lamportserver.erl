-module(lamportserver).
-export([clock/1,update/3,safe/2]).



clock(Nodes) ->
    [{Node,0} || Node <- Nodes].

update(Node, Time, Clock) -> lists:keyreplace(Node, 1, Clock, {Node, Time}).


% If nodes time is greater than time then it is safe to print
safe(Time,Clock) ->
    Safe = lists:foldl(fun({_,T},Acc) -> 
            if Time < T -> Acc ;
            true -> Acc + 1
            end
        end,0, Clock),
    if Safe  > 0 -> false;
        true -> true
    end.