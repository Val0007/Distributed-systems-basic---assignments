-module(dijkstra).
-export([table/2,route/2]).

% {berlin,2,paris} {berlin,3,stockholm}
% Why did we make entry/2 return 0
% if the node is not found
%not trying to "discover" new destinations, just find better paths to known ones
%keeps the routing table size predictable
% [{london, infinity, unknown}, {france, infinity, unknown}, {stockholm, infinity, unknown}]



entry(Node, Sorted) ->
    % [{paris,0,paris},{berlin,inf,unknown}]
    case lists:filter(fun({N,_,_}) -> Node == N end, Sorted) of
        [] -> 0;
        [{_, inf, _} | _] -> 
            10000;
        [{_, Hops, _} | _] -> Hops
    end.

replace(Node, N, Gateway, Sorted) ->
    NewList = lists:keydelete(Node,1,Sorted),
    Tuple = {Node,N,Gateway},
    F = fun({_,Hop1,_},{_,Hop2,_}) -> Hop1 =< Hop2 end,
    NewSorted = lists:sort(F,[Tuple|NewList]),
    NewSorted.


update(Node, N, Gateway, Sorted) ->
        % [{paris,0,paris},{berlin,1,paris}]
    case entry(Node,Sorted) of
            0 -> Sorted;
            Hops -> 
                if Hops > N ->
                    replace(Node,N,Gateway,Sorted);
                true ->
                        Sorted
                end
    end.

% ITERATE
% [{london,2,stockholm},{berlin,inf,unknown}] , [{london,[berlin]}]
% Process SortedList sequentially , remove the first element and process {london,2,stockholm}
% we add {london,stockholm} to the routing table , stockhom to london is 2 hops for example
% we check for direct links from london -> [berlin]
% we created a new sortedlist 
% NewSortedlist = [{berlin,2+1,london}]
% iterate() -> {london,stockholm} , {berlin,london}


iterate(Sorted, Map, Table) ->
    case Sorted of
        [] -> Table;
        [{_,inf,_}|_] -> Table;
        [{Node,Hop,Gateway}|T] -> 
            NewTable = [{Node,Gateway}|Table],
            case map:reachable(Node,Map) of
                false ->  iterate(T,Map,NewTable);
                {_,ReachableNodes} ->
                io:format("~nReachable is ~p~n",[ReachableNodes]),
                io:format("~nNode is ~p, Gateway is ~p~n",[Node,Gateway]),
                NewSorted = lists:foldl(fun(ReachableNode , SortedList) -> 
                update(ReachableNode,Hop+1,Node,SortedList)
                end,T,ReachableNodes),
                iterate(NewSorted,Map,NewTable)
            end
    end.



% We have gateways and map - [paris, madrid], [{madrid,[berlin]}, {paris, [rome,madrid]}]
% we make the InitialSortedList from that - [{madrid,0,madrid},{paris,0,paris},{berlin,inf,unknown},{rome,inf,unknown}]
% madrid and paris are themselves gateways , so can directly send to them , no need of the next hop location

table(Gateways, Map) ->
    io:format("initial gateways : ~p~n  ", [Gateways]),
    AllNodes = map:all_nodes(Map),
    InitialSortedList = makeinitialsortedlist(AllNodes,[]),
    NewSortedlist = makegateway(Gateways,InitialSortedList),
    io:format("sorted list before iterate : ~p~n  ", [NewSortedlist]),
    io:format("Map is : ~p~n  ", [Map]),
    iterate(NewSortedlist,Map,[]).

% Table - [{rome,paris},{paris,paris},{madrid,madrid}]
route(Node, Table) ->
    case lists:keyfind(Node,1,Table) of
        false -> notfound;
        {_,Gateway} -> {ok,Gateway}
    end.





% % {london, inf, unknown}, {paris, 0, paris},        
makegateway(Gateways,SortedList) ->
    case Gateways of
        [Gateway|T] -> 
            NewSortedlist = update(Gateway,0,Gateway,SortedList),
            makegateway(T,NewSortedlist);
        [] -> SortedList
    end.

% {berlin, inf, unknown}
makeinitialsortedlist(AllNodes,Accumlator) ->
    case AllNodes of
        [Node|T] -> makeinitialsortedlist(T,[{Node,inf,unknown}|Accumlator]);
        [] -> Accumlator
    end.


