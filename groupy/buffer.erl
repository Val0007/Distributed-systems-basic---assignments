-module(buffer).
-export([new/0,add/2,getnext/2]).


new() -> #{}.

% Map is easier to add compared to list , if message 6 arrives then i have to loop and check in a list like queue
add({Seq, Msg}, Buffer) ->
    maps:put(Seq, Msg, Buffer).

getnext(N, Buffer) ->
    case maps:find(N, Buffer) of
        {ok, Msg} -> {ok, Msg};
        error -> {notavailable}
    end.
