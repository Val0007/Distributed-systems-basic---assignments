-module(funs).
-export([test/0,total/1,total2/1,oddevenLists/3]).
-import(lists, [map/2, sum/1]).


% When you pass in a small cased variable it automatically becomes an atom 
% and its a case of pattern matching
% COMMA after 'end' because it's part of an assignment , its not a control structure like if , case etc
test() -> 
    MultiplyOrDivide = fun({m,M}) -> M * 2 ;
                           ({d,D}) -> D/2 
                        end,

    MultiplyOrDivide({m,5}).



total(L) ->
        sum(map(fun({What, N}) -> cost(What) * N end, L)).


% "more clauses of this function coming"
% if we used . then it means ending no more
cost(apple) -> 10;
cost(lemon) -> 15;

cost(Fruit) -> 
    case Fruit of
        apple -> 10;
        oranges -> 20
    end.



% SAME CASE WITH LIST COMPREHENSION , 
% VARIABLE NAMES NEED TO BE IN CAPITAL CASING FOR FUCKS SAKE
total2(L) -> sum([ cost(Name) * Number || {Name,Number} <- L]).

%  [ how to do || {what you want} <- List]



% GUARDS
%  arguments when condition -> result ;
oddevenLists(L,Odd,Even) ->
    case L of 
        [] -> {Odd,Even};
        [H|T] when H rem 2 =/= 0  -> oddevenLists(T,[H | Odd],Even) ;
        [H|T] -> oddevenLists(T,Odd,[H | Even]) 
    end.

% [] -> going to the end of the list , should say what we want to return
% IF WE WANT IN ORDER USE lists:reverse/1 , dont implement
% [Element|List] - adds an element to the front of a list (normal pattern)
% [List|Element] - tries to add a list to the front of a non-list (creates improper list)




