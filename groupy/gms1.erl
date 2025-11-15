-module(gms1).
-export([start/1,start/2]).

start(Id) ->
    Self = self(),
    {ok, spawn_link(fun()-> init(Id, Self) end)}.

init(Id, Master) ->
    leader(Id, Master, [], [Master]).

start(Id, Grp) ->
        Self = self(),
        {ok, spawn_link(fun()-> init(Id, Grp, Self) end)}.

init(Id, Grp, Master) ->
        Self = self(),
        % We send the master of the leader the join message , and it sends to the leader to accept slave and view is multicasted to every gms  
        Grp ! {join, Master, Self},
        receive
            {view, [Leader|Slaves], Group} ->
                Master ! {view, Group},
                slave(Id, Master, Leader, Slaves, Group)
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
        stop -> ok
     end.

bcast(_,Msg,Slaves) ->
    lists:foreach(fun(Node) -> Node ! Msg end, Slaves).