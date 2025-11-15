-module(map).
-export([new/0,update/3,reachable/2,all_nodes/1]).


new() -> [].

% {berlin,[london,france]}
update(Node,Links,Map) ->
    NewMap = lists:keydelete(Node,1,Map),
    NewTuple = {Node,Links},
    [NewTuple|NewMap].


reachable(Node,Map) ->
    lists:keyfind(Node, 1, Map).

% [{berlin,[london,france]}] => [berlin,london,france]
all_nodes(Map) -> 
    lists:foldl(fun({Node,Nodes},Accumulator) ->  

            % //[london,france] checking if these are in the list , if not returning [france,london]
            NodeList = lists:foldl(fun(N,A) -> 
             case lists:member(N,Accumulator) of 
             true -> A;
             false -> [N | A] 
             end 
            end, [], Nodes),
            
            case lists:member(Node,Accumulator) of
            true -> lists:append(NodeList,Accumulator);
            false -> 
            AddNode = [Node|NodeList],    
            lists:append(AddNode,Accumulator)
            %returning the Accumulator
            end
            end , [] , Map).



% map:all_nodes([{berlin,[london,france]},{france,[austria]}]).
% [austria,berlin,france,london]