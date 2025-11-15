-module(history).
-export([new/1,update/3]).


% THIS IS TO BLOCK MESSAGES FROM OURSELF , WHICH LEAD TO SELF LOOPS , We dont want to process our own messages
new(Name) ->
    [{Name, infinity}].

update(Node, N, History) ->
    case lists:keyfind(Node, 1, History) of 
        {_,LastSeen} ->
            if N > LastSeen ->
                {new, lists:keyreplace(Node, 1, History, {Node, N})};
            true -> old
            end;
        false ->
            {new , [{Node, N} | History]}
    end.