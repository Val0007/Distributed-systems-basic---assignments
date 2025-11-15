-module(gms2).
-export([start/1,start/2]).

start(Id) ->
    Rnd = rand:uniform(1000),
    Self = self(),
    {ok, spawn_link(fun()-> init(Id, Rnd,Self) end)}.

init(Id, Rnd,Master) ->
	rand:seed(exsplus, {Rnd, Rnd, Rnd}),
    leader(Id, Master, [], [Master]).

start(Id, Grp) ->
        Self = self(),
        Rnd = rand:uniform(1000),
        {ok, spawn_link(fun()-> init(Id, Grp, Self,Rnd) end)}.

init(Id, Grp, Master,Rnd) ->
	rand:seed(exsplus, {Rnd, Rnd, Rnd}),
        Timeout = 3000,
        Self = self(),
        % We send the master of the leader the join message , and it sends to the leader to accept slave and view is multicasted to every gms  
        Grp ! {join, Master, Self},
        io:format("Sent join request to leader ~p",[Id]),
        receive
            {view, [Leader|Slaves], Group} ->
                erlang:monitor(process, Leader),
                Master ! {view, Group},
                slave(Id, Master, Leader, Slaves, Group)
        after Timeout ->
                    Master ! {error, "no reply from leader"}
        end.


leader(Id, Master, Slaves, Group) ->
    receive
        % own master or peer node
        {mcast, Msg} ->
            % multicasted and sent to application
            bcast(Id, {msg, Msg}, Slaves),
            Master ! Msg,
            leader(Id, Master, Slaves, Group);
        {join, Wrk, Peer} ->
    % application and peer added to the end of the list
            Slaves2 = lists:append(Slaves, [Peer]),
            Group2 = lists:append(Group, [Wrk]),
            % new view is multicasted , leader at the beginning
            bcast(Id, {view, [self()|Slaves2], Group2}, Slaves2),
            Master ! {view, Group2},
            leader(Id, Master, Slaves2, Group2);
        stop ->ok
    end.


slave(Id, Master, Leader, Slaves, Group) ->
    receive
        % msg from application
        {mcast, Msg} ->
            Leader ! {mcast, Msg},
            slave(Id, Master, Leader, Slaves, Group);
        {join, Wrk, Peer} ->
            % request to add from application , send to leader
            Leader ! {join, Wrk, Peer},
            slave(Id, Master, Leader, Slaves, Group);
        {msg, Msg} ->
            % msg from leader
            Master ! Msg,
            slave(Id, Master, Leader, Slaves, Group);

        {view, [Leader|Slaves2], Group2} ->
            % master only needs application id's
            Master ! {view, Group2},
            slave(Id, Master, Leader, Slaves2, Group2);

        {view,[NewLeader|Slaves2],Group2} ->
            erlang:monitor(process, NewLeader),
            Master ! {view, Group2},
            slave(Id, Master, NewLeader, Slaves2, Group2);

        {'DOWN', _Ref, process, DeadProcess, _Reason} ->
                % Only care about Down if it matches current leader
                case DeadProcess of
                    Leader ->
                        election(Id, Master, Slaves, Group),
                        slave(Id, Master, Leader, Slaves, Group);
                    _ ->
                        slave(Id, Master, Leader, Slaves, Group)
                end;

        stop -> ok
     end.

election(Id, Master, Slaves, [_|Group]) ->
        Self = self(),
        case Slaves of
            % we become the leader if we are first in the queue or we just monitor the new leader
            [Self|Rest] ->
                io:format("I am the leader ~p",[Id]),
                bcast(Id, {view, Slaves, Group}, Rest),
                Master ! {view, Group},
                leader(Id, Master, Rest, Group);
            [NewLeader|Rest] ->
                erlang:monitor(process, NewLeader),
                slave(Id, Master, NewLeader, Rest, Group)
        end.


bcast(Id, Msg, Nodes) ->
    lists:foreach(fun(Node) -> Node ! Msg, crash(Id) end, Nodes).

crash(Id) ->
    case rand:uniform(250) of
        85 ->
            io:format("leader ~w: crash~n", [Id]),
            exit(no_luck);
        _ ->
            ok
    end.