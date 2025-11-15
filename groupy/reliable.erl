-module(reliable).
-export([start/1,start/2]).

start(Id) ->
    Rnd = rand:uniform(1000),
    Self = self(),
    {ok, spawn_link(fun()-> init(Id, Rnd,Self) end)}.

init(Id, Rnd,Master) ->
    Map = buffer:new(),
	rand:seed(exsplus, {Rnd, Rnd, Rnd}),
    leader(Id, Master,0, [], [Master],Map).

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
                Map = buffer:new(),
                slave(Id, Master,Leader,N, Slaves, Group,Map)
        after Timeout ->
                    Master ! {error, "no reply from leader"}
        end.


leader(Id, Master, N,Slaves, Group,Buffer) ->
    receive
        % own master or peer node
        {mcast, Msg} ->
            % multicasted to peers and sent to application
            bcast(Id, {msg,N+1, Msg}, Slaves),
            NewBuffer = buffer:add({N+1,{msg,N+1, Msg}},Buffer),
            Master ! Msg,
            leader(Id, Master, N+1,Slaves, Group,NewBuffer);
        
    {join, Wrk, Peer} ->
    % application and peer added to the end of the list
            Slaves2 = lists:append(Slaves, [Peer]),
            Group2 = lists:append(Group, [Wrk]),
            % new view is multicasted , leader at the beginning
            bcast(Id, {view, N+1,[self()|Slaves2], Group2}, Slaves2),
            NewBuffer = buffer:add({N+1,{view, N+1,[self()|Slaves2], Group2}},Buffer),
            Master ! {view, Group2},
            leader(Id, Master, N+1,Slaves2, Group2,NewBuffer);

        {request , Seq , Peer} ->
            case buffer:getnext(Seq,Buffer) of 
                {ok,Request} -> 
                    io:format("sending request msg to ~p msg:~p",[Peer,Request]),
                    Peer ! {msg,Seq,Request},
                    leader(Id, Master, N,Slaves, Group,Buffer);
                {notavailable} -> 
                     %bcast to peers
                    leader(Id, Master, N,Slaves, Group,Buffer)
            end;
        
        stop ->ok
    end.


slave(Id, Master, Leader,N, Slaves, Group,Buffer) ->
    receive
        % msg from application
        {mcast, Msg} ->
            Leader ! {mcast, Msg},
            slave(Id, Master, Leader,N, Slaves, Group,Buffer);
       
     {join, Wrk, Peer} ->
            % request to add from application , send to leader
            Leader ! {join, Wrk, Peer},
            slave(Id, Master, Leader,N, Slaves, Group,Buffer);

        % when the application state changes 
        {msg, I,Msg}  ->
            % Accept new expected msg from leader
        case I of
            N1 when N1 == N + 1 ->
                % expected message
                Master ! Msg,
                Buffer1 = buffer:add({I, Msg}, Buffer),
                % flush consecutive buffered messages
                {NewN} = flush_buffer(Buffer1, I + 1, Master),
                slave(Id, Master, Leader, NewN,Slaves, Group, Buffer1);

            N1 when N1 > N + 1 ->
                % future message , buffer the message
                Buffer1 = buffer:add({I, Msg}, Buffer),
                % request missing messages
                Leader ! {request, N + 1, self()},
                % keep the same state except the buffer
                slave(Id, Master, Leader, N, Slaves, Group, Buffer1);

            _ ->
                %old message
                slave(Id, Master, Leader, N, Slaves, Group, Buffer)
        end;

        {view, I ,[Leader|Slaves2], Group2} ->
            case I of
                N1 when N1 == N + 1 ->
                    % expected message
                    Master ! {view, Group2},
                    Buffer1 = buffer:add({I,  {view, I ,[Leader|Slaves2], Group2}}, Buffer),
                    % flush consecutive buffered messages
                    {NewN} = flush_buffer(Buffer1, I + 1, Master),
                    slave(Id, Master, Leader,NewN, Slaves2, Group2,Buffer1);
    
                N1 when N1 > N + 1 ->
                    % future message , buffer the message
                    Buffer1 = buffer:add({I, {view, I ,[Leader|Slaves2], Group2}}, Buffer),
                    % request missing messages
                    Leader ! {request, N + 1, self()},
                    % keep the same state except the buffer
                    slave(Id, Master, Leader, N, Slaves, Group, Buffer1);
    
                _ ->
                    %old message
                    slave(Id, Master, Leader, N, Slaves, Group, Buffer)
            end;

        % HERE MAIN AIM IS TO UPDATE THE LEADER
        {view,I,[NewLeader|Slaves2],Group2} ->
            case I of
                N1 when N1 == N + 1 ->
                    % expected message
                    erlang:monitor(process, NewLeader),
                    Master ! {view, Group2},
                    Buffer1 = buffer:add({I,  {view, I ,[NewLeader|Slaves2], Group2}}, Buffer),
                    {NewN} = flush_buffer(Buffer1, I + 1, Master),
                    slave(Id, Master, NewLeader,NewN, Slaves2, Group2,Buffer1);

                N1 when N1 > N + 1 ->
                    erlang:monitor(process, NewLeader),
                    Buffer1 = buffer:add({I,  {view, I ,[NewLeader|Slaves2], Group2}}, Buffer),
                    Leader ! {request, N + 1, self()},
                    slave(Id, Master, NewLeader,I, Slaves2, Group2,Buffer1);
    
                _ ->
                    erlang:monitor(process, NewLeader),
                    %old message
                    slave(Id, Master, Leader, N, Slaves, Group, Buffer)
            end;

        {'DOWN', _Ref, process, DeadProcess, _Reason} ->
                % Only care about Down if it matches current leader
                case DeadProcess of
                    Leader ->
                        io:format("received down message from leader - ~p~n",[Id]),
                        election(Id, Master,N ,Slaves, Group,Buffer);
                    _ ->
                        io:format("received down message but not leader means already updated - ~p~n",[Id]),
                        slave(Id, Master, Leader,N, Slaves, Group,Buffer)
                    end;

        stop -> ok
     end.

election(Id, Master,N, Slaves, [_|Group],Buffer) ->
        Self = self(),
        case Slaves of
            % we become the leader if we are first in the queue or we just monitor the new leader
            [Self|Rest] ->
                io:format("I am the leader ~p~n",[Id]),

                % reset the view for all nodes
                % slaves = [self|Rest]
                bcast(Id, {view, N+1, Slaves, Group}, Rest),
                NewBuffer = buffer:add({N+1,{view, N+1, Slaves, Group}},Buffer),
                Master ! {view, Group},
                leader(Id, Master, N+1,Rest, Group,NewBuffer);
            [NewLeader|Rest] ->
                erlang:monitor(process, NewLeader),
                slave(Id, Master, NewLeader, N, Rest, Group,Buffer)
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

flush_buffer(Buffer, I, Master) ->
    case buffer:getnext(I,Buffer) of
        {ok,Msg} -> 
            case Msg of 
                {view, _ ,_, Group2} -> Master ! {view,Group2};
                {msg, _,Msg} -> Master ! Msg
            end,
            flush_buffer(Buffer,I+1,Master);
            % Return last processed, not next expected
        {notavailable} -> {I-1}
    end.
