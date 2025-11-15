-module(hello).
-export([world/0, myname/0,fac/1 , guessMember/2,sumofList/1,map/2,multiply/1,reverse/1,reverse2/2,palindromechecker/1,reverse3/2,lengthofList/2]).


world() -> 
    io:format("Hello, World!~n").


myname() -> 
    Valman = "hello valman" ,
    io:format("Hello ~s ~n" , [Valman]) .

fac(N) -> 
    if
        N == 0 -> 1 ; 
        N > 0 -> N * fac(N-1) 
    end .


guessMember(L,N) ->
    case L of
        [] -> "Not found" ;
        [N | _] -> "Found";
        [ _ | T ] -> guessMember(T,N)
    end.

lengthofList(List,Accumlator) ->
    case List of
        [] -> Accumlator;
        [_|T] -> lengthofList(T,Accumlator+1)
    end.


sumofList([1,2,3]) -> 100 ;
sumofList(L) -> 
    case L of
        [] -> 0 ;
        [H|T] -> H + sumofList(T)
    end.


multiply(X) -> X*2.

map(Function , List) ->
    case List of 
        [] -> [];
        [H|T] -> [Function(H) | map(Function,T)]
    end .


reverse(List) -> 
    case List of
        [] -> [];
        [H|T] -> [reverse(T)|H]
    end .
% hello:reverse([1,2,3]).
% [[[[]|3]|2]|1]


% Here A is the accumlator list , we want that in the result
% we want the entire A as the answer because we are not taking anything out as we did in the previous things
% only the final A is returned , we dont have add or concatenate any other with this final result !
reverse2(List,A) ->
    case List of
        [] -> A;
        [H|T] -> reverse2(T,[H|A])
    end.

palindromechecker(Word) ->
    Reversed = reverse2(Word, []),
    io:format("Original: ~s, Reversed: ~s~n", [Word, Reversed]),
    case Reversed of
        Word -> "yes";
        _ -> "NO"
    end.


reverse3(List,Accumlator) ->
    case List of
        [] -> Accumlator ;
        [H|T] -> reverse3(T,[H|Accumlator])
    end.


