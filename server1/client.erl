-module(client).
-export([start_client/0]).

start_client()->
    {ok,Socket} = gen_tcp:connect("localhost",2345,[binary,{packet,4}]),
    ok = gen_tcp:send(Socket, term_to_binary("HIII")),
    receive
        {tcp,Socket,Bin} ->
            io:format("~s~n",[binary_to_term(Bin)]),
            gen_tcp:close(Socket)
    end.
