-module(node).
-export([start/1, start/2]).
-define(Stabilize, 100).
-define(Timeout, 10000).


start(Id) ->
    start(Id, nil).

start(Id, Peer) ->
    timer:start(),
    spawn(fun() -> init(Id, Peer) end).

init(Id, Peer) ->
    Predecessor = nil,
    {ok, Successor} = connect(Id, Peer),
    schedule_stabilize(),
    node(Id, Predecessor, Successor).
    
connect(Id, nil) ->{ok, {Id,self()}};

connect(Id, Peer) ->
    Qref = make_ref(),
    Peer ! {key, Qref, self()},
    receive
        {Qref, Skey} ->
            io:format("Got successor for ~p",[Id]),
            {ok,{Skey,Peer}}
    after ?Timeout ->
        io:format("Time out: no response~n",[])
    end.


node(Id, Predecessor, Successor) ->
    receive
        {key, Qref, Peer} ->
            Peer ! {Qref, Id},
            node(Id, Predecessor, Successor);
        
        {notify, New} ->
            Pred = notify(New, Id, Predecessor),
            node(Id, Pred, Successor);

        {request, Peer} ->
            request(Peer, Predecessor),
            node(Id, Predecessor, Successor);

        {status, Pred} ->
            Succ = stabilize(Pred, Id, Successor),
            node(Id, Predecessor, Succ);

        stabilize ->
            stabilize(Successor),
	        node(Id, Predecessor, Successor);

        probe ->
                create_probe(Id, Successor),
                node(Id, Predecessor, Successor);

        {probe, Id, Nodes, T} ->
                remove_probe(T, Nodes),
                node(Id, Predecessor, Successor);
        
        {probe, Ref, Nodes, T} ->
                    forward_probe(Ref, T, Nodes, Id, Successor),
                    node(Id, Predecessor, Successor)
    end.

stabilize(Pred, Id, Successor) ->
    {Skey, Spid} = Successor,
    case Pred of
        nil ->
            Spid ! {notify,{Id,self()}},
            Successor;
        {Id, _} ->
            % ITs pointing to us , no change
            Successor;
        {Skey, _} ->
            % Its pointing to itself , notify it that we exist 
            Spid ! {notify,{Id,self()}},
            Successor;
        {Xkey, Xpid} ->
            % Xkey wont be equal to Skey , cause then it would point to itself
            case key:between(Xkey, Id, Skey) of
                true ->
                        % Change our Successor to Xkey
                        Xpid ! {request,self()},
                        {Xkey,Xpid};
                false ->
                    % Xkey is not between , so change node's Predecessor to us
                    Spid ! {notify,{Id,self()}},
                    Successor
            end
    end.

% when a node is created
schedule_stabilize() ->
        timer:send_interval(?Stabilize, self(), stabilize).
    
% we do this this way so that the schedule function need not keep track of the Successor
stabilize({_, Spid}) ->
        Spid ! {request, self()}.


request(Peer, Predecessor) ->
    case Predecessor of
        nil ->
            Peer ! {status, nil};
        {Pkey, Ppid} ->
             Peer ! {status, {Pkey, Ppid}}
    end.

notify({Nkey, Npid}, Id, Predecessor) ->
    io:format("Got predecessor request from ~p to ~p",[Nkey,Id]),
    case Predecessor of
        nil ->
            {Nkey, Npid};
        {Pkey, _} ->
            case key:between(Nkey, Pkey, Id) of
            true ->
                {Nkey, Npid};
            false ->
                Predecessor 
            end
        end.


create_probe(Id, Successor) ->
    Msg = {probe, Id, [self()], erlang:monotonic_time(microsecond)},
    {_,Pid} = Successor,
    Pid ! Msg.

forward_probe(Ref, T, Nodes, _Id, Successor) ->
    {_, Pid} = Successor,
    Pid ! {probe, Ref, [self()|Nodes], T}.

remove_probe(T, _Nodes) ->
        Diff = erlang:monotonic_time(microsecond) - T,
        io:format("time taken for ring ~p ~n", [Diff]).