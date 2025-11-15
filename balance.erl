-module(balance).
-export([start/1]).

start(Balance) ->
    spawn(fun() -> server(Balance) end).


server(Balance) ->
    receive
        {deposit,X} ->
            server(Balance + X);
        {withdrawl,X} ->
            server(Balance - X);
        {checkBalance , PID} ->
            PID ! {balance , Balance},
            server(Balance);
        {quit} -> 
            ok
    end .


% 71> Account3 ! {checkBalance,self()}.
% {checkBalance,<0.284.0>}
% 72> receive Msg -> Msg .
% * 1:20: syntax error before: '.'
% 72> receive Msg -> Msg end.
% {balance,100}