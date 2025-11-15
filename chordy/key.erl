-module(key).
-export([generate/0,between/3]).


generate() ->
    Key = rand:uniform(1000000000),
    io:format("key is ~p",[Key]),
    Key.

% 5,6,1,2,3 key = 1
% FROM = 5 , To = 3
% From = 1 To = 6
between(Key, From, To) ->
    % wrap around , key should be greater than from , 6 > 3 , 6 =< 1 , (2,3,1)
    if ((Key > From) or (Key =< To)) and (From > To) -> true;

    (Key > From) and (Key =< To) and (From < To) -> true;

    From == To -> true; %we know that this is true if only one node is in the ring
    true -> false
    end.
    