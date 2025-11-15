-module(benchmark).
-export([bench/0]).

bench() ->
    Start = erlang:system_time(micro_seconds),
    % run(100, Host, Port),
    Count = runForASecondConcurrent(Start,0),
    io:format("number of requests per second with 40ms delay with 30 workers ~w~n",[Count]),
    Finish = erlang:system_time(micro_seconds),
    Finish - Start.

% runForASecond(Start,Count) -> 
%     Now = erlang:system_time(micro_seconds),
%     if Now - Start < 1000000 ->
%         request(),
%         runForASecond(Start,Count+1);
%     true -> Count
%     end.

runForASecondConcurrent(Start,Count) -> 
        Now = erlang:system_time(micro_seconds),
        if Now - Start < 1000000 ->
            spawn(fun() -> request(Count) end),
            runForASecondConcurrent(Start,Count+1);
        true -> Count
        end.

    

% run(N, Host, Port) ->
%     if  N == 0 -> ok;
%     true ->
%         request(Host, Port),
%         run(N-1, Host, Port)
%     end.

request(Count) ->
    {ok, Server} = gen_tcp:connect({127,0,0,1}, 8000, [list, {active,false}]),
    gen_tcp:send(Server, http:get("/")),
    Recv = gen_tcp:recv(Server, 0),
    case Recv of
        {ok, Data} ->
            io:format("RESPONSE: ~s ~p ~n", [Data,Count]);
        {error, closed} ->
            io:format("test: error: closed~p~n",[Count]);
        {error, econnreset} ->
            io:format("test: error: connection reset~p~n",[Count]);
        {error, Reason} ->
             io:format("test: error: ~p~n", [Reason])
    end.
    % gen_tcp:close(Server).



% first 100 requests after the server started was 82537 , 0.82s
% the subsequent 100 requests averaged in 50000 micro_seconds
% with each request having a 40ms delay , the time for 100 requests increased to 4.27 seconds.
% number of requests per second with 40ms delay 24
% requests per second without delay is 3736
% 1024032 micro seconds