-module(gms3).
-export([start/1,start/2]).

start(Id) ->
    Rnd = rand:uniform(1000),
    Self = self(),
    {ok, spawn_link(fun()-> init(Id, Rnd,Self) end)}.

init(Id, Rnd,Master) ->
	rand:seed(exsplus, {Rnd, Rnd, Rnd}),
    leader(Id, Master,0, [], [Master]).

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
        io:format("Sent join request to leader from ~p",[Self]),
        receive
            {view, N,[Leader|Slaves], Group} ->
                erlang:monitor(process, Leader),
                Master ! {view, Group},
                slave(Id, Master,Leader,N,{view, N,[Leader|Slaves], Group}, Slaves, Group)
        after Timeout ->
                    Master ! {error, "no reply from leader"}
        end.


leader(Id, Master, N,Slaves, Group) ->
    receive
        % own master or peer node
        {mcast, Msg} ->
            % multicasted to peers and sent to application

            bcast(Id, {msg,N+1, Msg}, Slaves),
            Master ! Msg,
            leader(Id, Master, N+1,Slaves, Group);
        {join, Wrk, Peer} ->
    % application and peer added to the end of the list
            Slaves2 = lists:append(Slaves, [Peer]),
            Group2 = lists:append(Group, [Wrk]),
            % new view is multicasted , leader at the beginning
            bcast(Id, {view, N+1,[self()|Slaves2], Group2}, Slaves2),
            Master ! {view, Group2},
            leader(Id, Master, N+1,Slaves2, Group2);
        stop ->ok
    end.


slave(Id, Master, Leader,N,Last, Slaves, Group) ->
    receive
        % msg from application
        {mcast, Msg} ->
            Leader ! {mcast, Msg},
            slave(Id, Master, Leader,N,{mcast, N ,Msg}, Slaves, Group);
       
     {join, Wrk, Peer} ->
            % request to add from application , send to leader
            Leader ! {join, Wrk, Peer},
            slave(Id, Master, Leader,N,{join, Wrk, Peer}, Slaves, Group);

        {msg, I,Msg} when I > N ->
            % Accept new msgs from leader
            Master ! Msg,
            slave(Id, Master, Leader,I,{msg, I,Msg}, Slaves, Group);

        {view, I ,[Leader|Slaves2], Group2} ->
            % master only needs application id's
            Master ! {view, Group2},
            slave(Id, Master, Leader,I,{view, I ,[Leader|Slaves2], Group2}, Slaves2, Group2);

        {view,I,[NewLeader|Slaves2],Group2} ->
            io:format("got message from new leader with N - ~p, my N - ~p~n",[I,N]),
            erlang:monitor(process, NewLeader),
            Master ! {view, Group2},
            slave(Id, Master, NewLeader,I,{view,I,[NewLeader|Slaves2],Group2}, Slaves2, Group2);

        {'DOWN', _Ref, process, DeadProcess, _Reason} ->
                % Only care about Down if it matches current leader
                case DeadProcess of
                    Leader ->
                        io:format("received down message from leader - ~p~n",[Id]),
                        election(Id, Master,N,Last ,Slaves, Group);
                    _ ->
                        io:format("received down message but not leader means already updated - ~p~n",[Id]),
                        slave(Id, Master, Leader,N,Last, Slaves, Group)
                    end;

        stop -> ok
     end.

election(Id, Master,N, Last, Slaves, [_|Group]) ->
        Self = self(),
        case Slaves of
            % we become the leader if we are first in the queue or we just monitor the new leader
            [Self|Rest] ->
                io:format("I am the leader ~p~n",[Id]),
                % Flush the last message to everyone with new slaves
                bcast(Id, Last, Rest),  %this will be N
                % reset the view for all nodes
                bcast(Id, {view, N+1, Slaves, Group}, Rest),
                Master ! {view, Group},
                leader(Id, Master, N+1,Rest, Group);
            [NewLeader|Rest] ->
                erlang:monitor(process, NewLeader),
                slave(Id, Master, NewLeader, N, Last, Rest, Group)
        end.


bcast(Id, Msg, Nodes) ->
    lists:foreach(fun(Node) -> Node ! Msg, crash(Id,Node) end, Nodes).

crash(Id,Node) ->
    case rand:uniform(250) of
        85 ->
            io:format("leader ~w: crash after sending to node ~p~n", [Id,Node]),
            exit(no_luck);
        _ ->
            ok
    end.