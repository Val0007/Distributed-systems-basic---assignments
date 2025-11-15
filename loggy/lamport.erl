-module(lamport).
-export([zero/0,inc/1,merge/2,leq/2]).

zero() -> 0.
inc(T) ->  T +1 .
merge(Ti, Tj) -> 
    if Ti > Tj -> Ti;
    true -> Tj
    end.

leq(Ti,Tj) ->
    if Ti =< Tj -> true;
    true -> false
    end.
