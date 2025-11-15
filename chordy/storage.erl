-module(storage).
-export([create/0,add/3,lookup/2,merge/2,split/3]).

create() -> [].

add(Key, Value, Store) ->
    lists:keystore(Key, 1, Store, {Key, Value}).
    % even if duplicate keys come , the value will be replaced and duplicates wont exist

lookup(Key, Store) ->
        case lists:keyfind(Key, 1, Store) of 
            {K,Value} -> {K,Value};
            false -> false
        end.

split(From, To, Store) ->
    lists:foldl(
            fun({Key, Value}, {Updated, Rest}) ->
                case key:between(Key, From, To) of
                        true ->
                            {[{Key, Value} | Updated], Rest};
                        false ->
                            {Updated, [{Key, Value} | Rest]}
                    end
                end,
                {[], []},  
                Store
            ).

merge(Entries, Store) ->
    lists:append(Entries,Store).
