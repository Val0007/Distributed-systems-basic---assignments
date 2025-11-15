-module(server).
-export([start_server/0]).

start_server() ->
    {ok, Listen} = gen_tcp:listen(2345, [binary, {packet,4}, {reuseaddr, true}, {active, true}]),
    handler(Listen).

handler(Listen)->
    {ok, Socket} = gen_tcp:accept(Listen),
    Pid  = spawn(fun() -> loop(Socket) end),
    gen_tcp:controlling_process(Socket, Pid),        % Transfer ownership to worker
    handler(Listen).


loop(Socket) -> 
    receive
        {tcp,Socket,Bin} ->
            Str = binary_to_term(Bin),
            io:format("Server (unpacked) ~p~n",[Str]),
            Reply = "YOO",
            gen_tcp:send(Socket, term_to_binary(Reply)),
            loop(Socket);
        {tcp_closed,Socket} ->
            io:format("Server socket closed~n")
    end.