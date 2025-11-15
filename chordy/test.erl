-module(test).
-export([run/0]).
-define(Timeout, 1000).

run() ->
    A = start(node3),
    start(node3, 4, A), % Start 4 more nodes
    timer:sleep(1000),  % Wait for stabilization

    A ! probe,
    timer:sleep(1000),
    Keys = keys(100),
    add_all(Keys, A),   % Changed function name to avoid conflict
    check(Keys, A).

start(Module) ->
    Id = key:generate(),
    apply(Module, start, [Id]).

start(Module, P) ->
    Id = key:generate(),
    apply(Module, start, [Id, P]).

start(_, 0, _) ->
    ok;
start(Module, N, P) ->
    start(Module, P),
    start(Module, N-1, P).

%% Add a single key-value pair
add(Key, Value, P) ->
    Q = make_ref(),
    P ! {add, Key, Value, Q, self()},
    receive
        {Q, ok} ->
            ok
    after ?Timeout ->
        {error, "timeout"}
    end.

lookup(Key, Node) ->
    Q = make_ref(),
    Node ! {lookup, Key, Q, self()},
    receive
        {Q, Value} ->
            Value
    after ?Timeout ->
        {error, "timeout"}
    end.

keys(N) ->
    lists:map(fun(_) -> key:generate() end, lists:seq(1, N)).

%% Add all keys - renamed to avoid conflict with add/3
add_all(Keys, P) ->
    lists:foreach(fun(K) -> add(K, gurka, P) end, Keys).

check(Keys, P) ->
    T1 = erlang:monotonic_time(microsecond),
    {Failed, Timeout} = check(Keys, P, 0, 0),
    T2 = erlang:monotonic_time(microsecond),
    Done = (T2 - T1) div 1000,  % Fixed: Added parentheses and T2
    io:format("~w lookup operation in ~w ms ~n", [length(Keys), Done]),
    io:format("~w lookups failed, ~w caused a timeout ~n", [Failed, Timeout]).

check([], _, Failed, Timeout) ->
    {Failed, Timeout};
check([Key|Keys], P, Failed, Timeout) ->
    case lookup(Key, P) of
        {Key, _} ->
            check(Keys, P, Failed, Timeout);
        {error, _} ->
            check(Keys, P, Failed, Timeout+1);
        false ->
            check(Keys, P, Failed+1, Timeout)
    end.






