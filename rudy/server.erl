-module(server).
-export([start/1, stop/0]).

% We dont want to shut the shell everytime . run it as a separate process
start(Port) -> register(rudy, spawn(fun() -> init(Port) end)).
stop() ->     exit(whereis(rudy), "time to die").


init(Port) ->
    {ok,ListeningSocket} = gen_tcp:listen(Port, [list, {active, false}, {reuseaddr, true}]),
    % String will be a list of integers , not binary
    handler(ListeningSocket).

% do all the handlers work for a single socket ?

handler(ListeningSocket)->
    % //listening for connections and opening sockets
    {ok,Socket} = gen_tcp:accept(ListeningSocket),
    % gen_tcp:close(ListeningSocket),
    request(Socket),
    handler(ListeningSocket).

request(Socket) -> 
    Recv  = gen_tcp:recv(Socket,0),
    % //reads all available data
    case Recv of
        {ok,Str} -> 
            % Binary will be from erlang programmes if that's the intention
            HttpString = Str,
            Reply = http:parse_request(HttpString),
            io:format("~p",[Reply]),
            reply(Reply,Socket)
    end.



reply({{_,Paths,Queries,_},_,Body},Sender) ->
        io:format("~s",[Body]),
        io:format("~p",[Paths]),
        io:format("~p",[Queries]),

        case Paths of
            [[]|_] ->
                io:format("~s",[http:ok("from server")]),
                gen_tcp:send(Sender, http:ok("from server"));
            _ ->
                timer:sleep(40),

                % TO serve as downloadable files
        %         Headers = "HTTP/1.1 200 OK\r\n" ++
        % "Content-Type: application/octet-stream\r\n" ++
        % "Content-Disposition: attachment ;\r\n" ++
        % "Connection: close\r\n\r\n",

            % To serve as html files
                Headers = "HTTP/1.1 200 OK\r\n" ++
                "Content-Type: text/html\r\n" ++
                "Connection: close\r\n\r\n",
                FilePath = filename:join(Paths),
    % ["home","index.html"]
                gen_tcp:send(Sender, Headers),
                file:sendfile(FilePath,Sender)
        end, 
        gen_tcp:close(Sender).
