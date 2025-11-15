-module(calcConsumer).
-export([start/0]).


start() ->
    spawn(fun() -> consume() end).

consume() -> 
    {calculatorservice, 'node1@SINGs-MacBook-Air'} ! {add, 4, 5, self()},
    receive
        {answer,A} -> io:format("~p",[A]),
        consume()
    end.