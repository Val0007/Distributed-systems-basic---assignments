-module(http).
-export([parse_request/1,ok/1,get/1]).
-import(lists,[]).


parse_request(R0) ->
    {Request, R1} = request_line(R0),
    {Headers, R2} = headers(R1,[]),
    {Body, _} = {R2,[]},
    {Request, Headers, Body}.


request_line([$G,$E,$T,32|Rest]) ->
    [$/|R0] = Rest,
    {R1,Paths,Queries} = getPaths(R0,[],0),
    {Ver, R2} = http_version(R1),
    [13,10|R3] = R2,  
    % takes the first \r\n , starting of header and gives it
    {{get,Paths,Queries,Ver},R3}.



% request_uri(Rest , Accumlator) ->
%     case Rest of 
%         [32|R] -> {lists:reverse(Accumlator),R};
%         [Letter|R] -> request_uri(R,[Letter|Accumlator])
%     end. 


http_version([$H, $T, $T, $P, $/, $1, $., $1 | R0]) ->
        {v11, R0};
http_version([$H, $T, $T, $P, $/, $1, $., $0 | R0]) ->
        {v10, R0}.


% R is list of letters , seperated by \r\n
headers(R,Accumlator) -> 
    case R of
        [13,10|Rest] -> {lists:reverse(Accumlator),Rest}; 
        % ending of headers

        % New Header
        % [_,Rest] -> then first letter will be removed  , this doesnt process them
        _ ->  
            {Acc,Remaining} = header(R,[]) , 
            headers(Remaining,[Acc|Accumlator])
        
    end.
        

header(R,Acc) -> 
    case R of
        % ending of current header
        [13,10|Rest] -> {lists:reverse(Acc),Rest};
        [Letter|Rest] -> header(Rest,[Letter|Acc])
    end.


ok(Body) ->
    "HTTP/1.1 200 OK \r\n\r\n" ++ "Hi" ++ Body.
get(URI) ->
    "GET " ++ URI ++ " HTTP/1.1\r\n" ++ "\r\n".



% home/index.html?mode=hi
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
                    {Path, Remaining, NewCheck,Continue} = getPath(Uri, [], Check),
                    if Continue == 0 ->
                        getPaths(Remaining, [Path|Accumulator], NewCheck);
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



