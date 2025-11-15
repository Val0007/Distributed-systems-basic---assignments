-module(calc).
-export([start/0]).

start() ->
    spawn(fun() -> calculator() end).

calculator()->
    receive
        {add , A , B, From} ->
            From ! {answer , A+B},
            calculator()

    end.
