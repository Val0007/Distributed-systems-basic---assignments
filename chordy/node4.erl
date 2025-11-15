-module(node4).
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
    node(Id, Predecessor, Successor,storage:create(),nil,storage:create()).
    
connect(Id, nil) ->{ok, {Id,nil,self()}};

connect(Id, Peer) ->
    Qref = make_ref(),
    Peer ! {key, Qref, self()},
    receive
        {Qref, Skey} ->
            io:format("Got successor for ~p",[Id]),
            Sref = monitor(Peer),
            {ok,{Skey,Sref,Peer}}
    after ?Timeout ->
        io:format("Time out: no response~n",[])
    end.


node(Id, Predecessor, Successor,Store,Next,Replica) ->
    receive
        {key, Qref, Peer} ->
            Peer ! {Qref, Id},
            node(Id, Predecessor, Successor,Store,Next,Replica);
        
        {notify, New} ->
            {Pred,NewStore,NewReplica} = notify(New, Id, Predecessor,Store,Replica),
            io:format("new pred is ~p",[Pred]),
            node(Id, Pred, Successor,NewStore,Next,NewReplica);

        {request, Peer} ->
            % send the predecessor our successor so that it knows our next 
            request(Peer, Predecessor,Successor),
            node(Id, Predecessor, Successor,Store,Next,Replica);

        {status, Pred,Nx} ->
            {Succ,Nxt} = stabilize(Pred,Nx, Id, Successor),
            node(Id, Predecessor, Succ,Store,Nxt,Replica);

        stabilize ->
            stabilize(Successor),
	        node(Id, Predecessor, Successor,Store,Next,Replica);

        {add, Key, Value, Qref, Client} ->
            Added = add(Key, Value, Qref, Client,Id, Predecessor, Successor, Store),
            node(Id, Predecessor, Successor, Added,Next,Replica);
        
        {lookup, Key, Qref, Client} ->
            lookup(Key, Qref, Client, Id, Predecessor, Successor, Store),
            node(Id, Predecessor, Successor, Store,Next,Replica);

        {handover, Elements,PartReplica} ->
            Merged = storage:merge(Store, Elements),
            MergedReplica = storage:merge(Replica, PartReplica),
            node(Id, Predecessor, Successor, Merged,Next,MergedReplica);

        {replicadd,Key,Value} ->
            NewReplica = replicaAdd(Key,Value,Replica),
            node(Id, Predecessor, Successor, Store,Next,NewReplica);

        {'DOWN', Ref, process, _, _} ->
                {Pred, Succ, Nxt,NewStore,NewReplica} = down(Ref, Predecessor, Successor, Next,Store,Replica),
                node(Id, Pred, Succ, NewStore, Nxt,NewReplica);


        probe ->
                create_probe(Id, Successor),
                node(Id, Predecessor, Successor,Store,Next,Replica);

        {probe, Id, Nodes, T} ->
                remove_probe(T, Nodes),
                node(Id, Predecessor, Successor,Store,Next,Replica);
        
        {probe, Ref, Nodes, T} ->
                    forward_probe(Ref, T, Nodes, Id, Successor),
                    node(Id, Predecessor, Successor,Store,Next,Replica);

        stop -> exit
    end.

stabilize(Pred, Nxt,Id, Successor) ->
    {Skey, Sref,Spid} = Successor,
    case Pred of
        nil ->
            Spid ! {notify,{Id,self()}},
            {Successor,Nxt};
        {Id, _,_} ->
            io:format("stabilizing ~p , success is ~p , next is ~p ",[Id,Skey,Nxt]),
            % ITs pointing to us , no change
            {Successor,Nxt};
        {Skey, _,_} ->
            % Its pointing to itself , notify it that we exist 
            Spid ! {notify,{Id,self()}},
            {Successor,Nxt};
        {Xkey,_, Xpid} ->
            % Xkey wont be equal to Skey , cause then it would point to itself
            case key:between(Xkey, Id, Skey) of
                true ->
                        % Change our Successor to Xkey
                        Xpid ! {request,self()},
                        Ref = monitor(Xpid),
                        drop(Sref),
                        {{Xkey,Ref,Xpid},Successor};
                false ->
                    % Xkey is not between , so change node's Predecessor to us
                    Spid ! {notify,{Id,self()}},
                    {Successor,Nxt}
            end
    end.

% when a node is created
schedule_stabilize() ->
        timer:send_interval(?Stabilize, self(), stabilize).
    
% we do this this way so that the schedule function need not keep track of the Successor
stabilize({_, _,Spid}) ->
        Spid ! {request, self()}.


% Next should be our successor , we need to send the predecessor of our successor 
request(Peer, Predecessor,Next) ->
    case Predecessor of
        nil ->
            Peer ! {status, nil,Next};
        {Pkey, Pref,Ppid} ->
             Peer ! {status, {Pkey,Pref, Ppid},Next}
    end.

notify({Nkey, Npid}, Id, Predecessor,Store,Replica) ->
    case Predecessor of
        nil ->
            {Keep,KeepReplica} = handover(Id, Store, Nkey, Npid,Replica),
            Nref = monitor(Npid),
            io:format(" New predecessor for ~p is ~p",[Id,Nkey]),
            {{Nkey,Nref, Npid},Keep,KeepReplica};
        {Pkey, Pref,_} ->
            case key:between(Nkey, Pkey, Id) of
            true ->
                {Keep,KeepReplica} = handover(Id, Store, Nkey, Npid,Replica),
                Nref = monitor(Npid),
                drop(Pref),
                io:format(" New predecessor for ~p is ~p",[Id,Nkey]),
                {{Nkey,Nref, Npid},Keep,KeepReplica};
            false ->
                {Predecessor,Store,Replica} 
            end
        end.


add(Key, Value, Qref, Client, Id, {Pkey, _,_}, {_, _,Spid}, Store) ->
    case key:between(Key,Pkey,Id) of
        true ->
            Client ! {Qref, ok},
            Spid ! {replicadd,Key,Value},
            storage:add(Key,Value,Store);
            false ->
                Spid ! {add, Key, Value, Qref, Client},
                Store
            end.

replicaAdd(Key, Value,Replica) ->
    storage:add(Key,Value,Replica).

lookup(Key, Qref, Client, Id, {Pkey, _,_}, Successor, Store) ->
    case key:between(Key,Pkey,Id) of
        true ->
            io:format("value getting looked up in node id: ~p",[Id]),
            Result = storage:lookup(Key, Store),
            Client ! {Qref, Result};
        false ->
            {_, _,Spid} = Successor,
            Spid ! {lookup, Key, Qref, Client}
    end.

handover(Id,Store, Nkey, Npid,Replica) ->
    % updated contains keys in the range between (Id,Nkey]
    {Rest, Keep} = storage:split(Id,Nkey, Store),
    {RestReplica,KeepReplica} =  storage:split(Id,Nkey, Replica),
    Npid ! {handover, Rest,RestReplica},
    {Keep,KeepReplica}.


create_probe(Id, Successor) ->
    Msg = {probe, Id, [self()], erlang:monotonic_time(microsecond)},
    {_,_,Pid} = Successor,
    Pid ! Msg.

forward_probe(Ref, T, Nodes, _Id, Successor) ->
    {Pkey,_,Pid} = Successor,
    io:format("forwarding proble to ~p ~n", [Pkey]),
    Pid ! {probe, Ref, [self()|Nodes], T}.

remove_probe(T, _Nodes) ->
        Diff = erlang:monotonic_time(microsecond) - T,
        io:format("time taken for ring ~p ~n", [Diff]).

monitor(Pid) ->
    io:format("monitoring ~p",[Pid]),
    erlang:monitor(process, Pid).

drop(nil) ->
    ok;
            
drop(Ref) ->
    erlang:demonitor(Ref, [flush]).

down(Ref, {PredID, Ref, _}, Successor, Next,Store,Replica) ->
    io:format("dropped ~p as predecessor",[PredID]),
    Merged = storage:merge(Store,Replica),
    {_,_,Spid} = Successor,
    Spid ! {handover,[],Replica},
    {nil,Successor,Next,Merged,[]};

down(Ref, Predecessor, {_, Ref, _}, {Nkey, _,Npid},Store,Replica) ->
    Nref = monitor(Npid),
    stabilize({Nkey, Nref ,Npid}), %send request to successor and know its Next
    {Predecessor, {Nkey, Nref, Npid}, nil,Store,Replica}.