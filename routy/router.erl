-module(router).
-export([start/2, stop/1]).


start(Reg, Name) -> register(Reg, spawn(fun() -> init(Name) end)).

stop(Node) -> 
    % Other processes can stop the router cleanly
    Node ! stop,
    unregister(Node).

init(Name) ->
    Intf = interfaces:new(),  
    Map = map:new(),
    Table = dijkstra:table(Intf, Map),
    % [{lund,infinity}] -> used as initial history
    Hist = history:new(Name), 
    router(Name, 0, Hist, Intf, Table, Map).

% NODE IS THE NAME OF THE ROUTER WHICH SENDS THE MSG

router(Name, N, Hist, Intf, Table, Map) ->
  receive
    {add, Node, Pid} ->
        %exit signal will always be sent -> ITS TAKEN CARE BY THE RUN TIME
        Ref = erlang:monitor(process,Pid),
        Intf1 = interfaces:add(Node, Ref, Pid, Intf),
        % update the reachable nodes
        Map1 = map:update(Name, interfaces:list(Intf1), Map),
        io:format("updating map "),
        % we need the new map to update our routing table
        Table1 = dijkstra:table(interfaces:list(Intf1), Map1),
        router(Name, N, Hist, Intf1, Table1, Map1);

    {remove, Node} ->
            {ok, Ref} = interfaces:ref(Node, Intf),
            erlang:demonitor(Ref),
            Intf1 = interfaces:remove(Node, Intf),
            Map1 = map:update(Name, interfaces:list(Intf1), Map),
            io:format("updating map "),
            Table1 = dijkstra:table(interfaces:list(Intf1), Map1),
            router(Name, N, Hist, Intf1, Table1, Map1);
    
    {'DOWN', Ref, process, _, _} ->
            {ok, Down} = interfaces:name(Ref, Intf),
            io:format("~w: exit recived from ~w~n", [Name, Down]),
            Intf1 = interfaces:remove(Down, Intf),
            Map1 = map:update(Name, interfaces:list(Intf1), Map),
            io:format("updating map "),
            Table1 = dijkstra:table(interfaces:list(Intf1), Map1),
            router(Name, N, Hist, Intf1, Table1, Map1);
    
    {status, From} ->
            From ! {status, {Name, N, Hist, Intf, Table, Map}},
            router(Name, N, Hist, Intf, Table, Map);
    
    {links, Node, R, Links} ->
            io:format("links ~p",[Links]),
            case history:update(Node, R, Hist) of
                % Only if this link is new then broadcast
                % broadcast the msg to routers that this router is connected to and monitors
                % Also updating the last seen counter of the router that started the broadcast as this broadcast was not this router's msg
                % BECAUSE ONLY THE router getting new connection is assumed to broadcast the links msg - its how we know who got new links
                {new, Hist1} ->
                    interfaces:broadcast({links, Node, R, Links}, Intf),
                    % links get changed {berlin,["stockholm"]} , routing table needs to be updated
                    io:format("updating map ~p",[Links]),
                    Map1 = map:update(Node, Links, Map),
                    % router(Name, N, Hist1, Intf, Table, Map1);
                    % we need the new map to update our routing table
                    Table1 = dijkstra:table(interfaces:list(Intf), Map1),
                    router(Name, N, Hist1, Intf, Table1, Map1);
                    % router(Name, N, Hist1, Intf, Table, Map1);
                old ->
                router(Name, N, Hist, Intf, Table, Map)
            end;

    {route, Name, From, Message} ->
                io:format("~w: received message ~s from : ~s ~n", [Name, Message,From]),
                router(Name, N, Hist, Intf, Table, Map);
    
    {route, To, From, Message} ->
            io:format("routing to (~s)", [To]),
            io:format("~s: routing message (~s)", [Name, Message]),
            io:format("Table is (~p)", [Table]),
            case dijkstra:route(To, Table) of
                    {ok, Gw} -> 
                        case interfaces:lookup(Gw, Intf) of
                            {ok, Pid} -> Pid ! {route, To, From, Message};
                            notfound -> ok
                         end;
                    notfound ->ok
            end,
            router(Name, N, Hist, Intf, Table, Map);

    {send, To, Message} ->
                self() ! {route, To, Name, Message},
                router(Name, N, Hist, Intf, Table, Map);

    % if map gets updated need to update routing table , should be automatic but we are going for inconsistency 
    update ->
                Table1 = dijkstra:table(interfaces:list(Intf), Map),
                router(Name, N, Hist, Intf, Table1, Map);
    
    % let other routers know that map has changed , to update their routing tables
    broadcast ->
                Message = {links, Name, N, interfaces:list(Intf)},
                interfaces:broadcast(Message, Intf),
                router(Name, N+1, Hist, Intf, Table, Map);


    % ROUTER EXITS and shuts down
    stop -> ok
   end.