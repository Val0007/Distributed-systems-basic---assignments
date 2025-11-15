-module(url).
-export([nano_get_url/0]).
-import(lists,[reverse/1]).


nano_get_url() ->
    nano_get_url("www.google.com").

nano_get_url(Host) ->
    {ok,Socket} = gen_tcp:connect(Host,80,[binary, {packet, 0}]),
    ok = gen_tcp:send(Socket, "GET / HTTP/1.0\r\n\r\n"),
    receive_data(Socket, []).

receive_data(Socket, SoFar) ->
    receive
        {tcp,Socket,Bin} -> receive_data(Socket, [Bin|SoFar]);
        {tcp_closed,Socket} ->
            Reversed = list_to_binary(reverse(SoFar)),
            io:format("~s~n",[Reversed]) 
        % because new fragments were added to the head of the list
    end.