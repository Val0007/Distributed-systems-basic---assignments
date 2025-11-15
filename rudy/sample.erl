-module(sample).
-export([sample/1]).

% 106> sample:sample("/home/index.html?mode=2&var=2 http").
% {"http",["home","index"],["mode=2","var=2"]}
sample(Uri) ->
    [$/|Rest] = Uri,
    getPaths(Rest,[],0).

% /home/index.html?mode=hi
getPaths(Uri, Accumulator, Check) ->
    case Check of
        1 -> 
            % path components over
            io:format("entering query mode"),
            {Queries,Rest} = getQuerys(Uri, []),
            {Rest, lists:reverse(Accumulator), Queries};
        0 ->
            % Still parsing path components
            case Uri of
                _ ->
                    {Path, Remaining, QueryCheck,Continue} = getPath(Uri, [], Check),
                    io:format("~s~n", [Path]),
                    if Continue == 0 ->
                        getPaths(Remaining, [Path|Accumulator], QueryCheck);
                    true ->
                        % probably ended with a space
                        {Remaining, lists:reverse([Path|Accumulator]), []}
                    end
            end
    end.

getPath(Uri,Accumlator,Check) ->
    % io:format("~s",[Uri]),
    case Uri of
        [32|Rest] -> {lists:reverse(Accumlator),Rest,Check,1};
        [$?|Rest] -> {lists:reverse(Accumlator),Rest,Check+1,0};
        [$/|Rest] -> {lists:reverse(Accumlator),Rest,Check,0};
        [Letter|Rest] -> getPath(Rest,[Letter|Accumlator],Check)
    end.


% mode=hi&user=2
getQuerys(Uri,Accumlator) ->
    case Uri of
        _ ->
            {Query,Remaining,Continue} = getQuery(Uri,[]),
            io:format("Query is ~p~n",[Query]),
            if Continue == 0 ->
                getQuerys(Remaining,[Query|Accumlator]);
            true ->
                {lists:reverse([Query|Accumlator]),Remaining}
            end
    end.

getQuery(Uri,Accumlator) ->
    case Uri of
        [32|Rest] -> {lists:reverse(Accumlator),Rest,1};
        [$&|Rest] -> {lists:reverse(Accumlator),Rest,0};
        [Letter|Rest] -> getQuery(Rest,[Letter|Accumlator])
    end.




