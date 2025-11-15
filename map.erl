-module(map).
-export([showmap/0]).


showmap() ->
     M = #{a => 2, b => 3, c=> 4, "a" => 1, "b" => 2, "c" => 4},
     io:format("~p",[maps:find(a,M)]),
     L = [1,2,3,4],
     Result = lists:foldl(fun(Value,Acc) -> Value+Acc end, 0, L),
     Result.