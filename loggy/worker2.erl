-module(worker2).
-export([start/5, stop/1, peers/2]).

start(Name, Logger, Seed, Sleep, Jitter) ->
    spawn_link(fun() -> init(Name, Logger, Seed, Sleep, Jitter) end).

stop(Worker) ->
    Worker ! stop.

init(Name, Log, Seed, Sleep, Jitter) ->
    % They’re just initial conditions for the generator’s math.
    % if we dont change the seed then we'll get the same random numbers cause of the VM
    % setting the seed does provide some randomness
    rand:seed(exsplus,{Seed,Seed,Seed}),
    receive

% Only want to start the sending and receive process after all processes are ready and alive
        {peers, Peers} ->
        Clock = vector:zero(),
        loop(Name, Log, Peers, Sleep, Jitter,Clock);
        stop ->ok   
        end.

% We could even send this information directly to the worker
peers(Wrk, Peers) ->
            Wrk ! {peers, Peers}.


loop(Name, Log, Peers, Sleep, Jitter,Clock)->
    % number between 1 and N
    Wait = rand:uniform(Sleep),
    receive
        {msg, Vector, Msg} ->
            MergedVector = vector:merge(Vector,Clock),
            UpdatedClock = vector:inc(Name,MergedVector),
            Log ! {log, Name, UpdatedClock, {received, Msg}},
            loop(Name, Log, Peers, Sleep, Jitter,UpdatedClock);
            stop ->ok;
            Error -> Log ! {log, Name, time, {error, Error}}
    after Wait ->
        Selected = select(Peers),
        UpdatedClock = vector:inc(Name,Clock),
        Meta = lists:flatten(io_lib:format("~p", [Selected])) ++ lists:flatten(io_lib:format("~p", [Name])),
        Message = {"hello" ++ Meta, rand:uniform(100)},
        Selected ! {msg, UpdatedClock, Message},
        % to simulate network delays when sending to the logger service
        jitter(Jitter),
        Log ! {log, Name, UpdatedClock, {sending, Message}},
        loop(Name, Log, Peers, Sleep, Jitter,UpdatedClock)
    end.

select(Peers) -> lists:nth(rand:uniform(length(Peers)), Peers).

jitter(0) -> ok;
jitter(Jitter) -> timer:sleep(rand:uniform(Jitter)).

