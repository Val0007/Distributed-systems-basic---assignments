-module(loggy).
-export([start/1, stop/1]).

% run extensive tests before you detect this
% in real life to detect unordered logging


start(Nodes) ->
    spawn_link(fun() ->init(Nodes) end).

init(Nodes) ->
        Clock = lamportserver:clock(Nodes),
        Queue = [],
        loop(Clock,Queue).

loop(Clock,Queue) ->
    receive
        {log, From, Time, Msg} ->
            NewClock = lamportserver:update(From,Time,Clock),
            % QUEUE IS IN DECENDING ORDER
            NewQueue = [{From,Time,Msg}|Queue],

            % MSGS WILL BE IN ASCENDING DUE TO HOW THE LIST IS RETURNED
            SafeMsg = lists:foldl(fun({Node,Counter,M},Acc) ->
                Safe = lamportserver:safe(Counter,Clock),
                if  Safe -> [{Node,Counter,M}|Acc];
                true -> Acc
                end    
            end,[],NewQueue
            ),
            SortedMessages = lists:keysort(2, SafeMsg),
            log(SortedMessages),

            UnsafeMsg = lists:foldl(fun({Node,Counter,M},Acc) ->
                Safe = lamportserver:safe(Counter,Clock),
                if  Safe -> Acc;
                true -> [{Node,Counter,M}|Acc]
                end    
            end,[],NewQueue
            ),

            loop(NewClock,UnsafeMsg);
        stop ->ok
    end.

log(SafeMsg) ->
        case SafeMsg of
            [] -> ok;
            [{Time, From, Msg}|T] ->
            io:format("log: ~w ~w ~p~n", [Time, From, Msg]),
            log(T)
        end.


stop(Logger) ->
    Logger ! stop.