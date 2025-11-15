-module(server2).
-export([start/1, stop/0]).

% We dont want to shut the shell everytime . run it as a separate process
start(Port) -> register(rudy, spawn(fun() -> init(Port) end)).
stop() -> 
    exit(whereis(worker_pool), "killing supervisor"),    
    exit(whereis(rudy), "time to die").

init(Port) ->
    {ok,ListeningSocket} = gen_tcp:listen(Port, [list, {active, false}, {reuseaddr, true}]),

    % CREATE WORKER supervisor , 20 workers at start
    WorkersPids = [spawn(fun() -> spawnworker() end) || _ <- lists:seq(1, 20)],
    WorkerPoolPid = spawn(fun() -> worker_pool_supervisor(WorkersPids, []) end),
    register(worker_pool, WorkerPoolPid),

    handler(ListeningSocket).


handler(ListeningSocket)->
    % //listening for connections on the open socket
    {ok,Socket} = gen_tcp:accept(ListeningSocket),

    % send the accepted request to worker pool
    worker_pool ! {connection,Socket},

    handler(ListeningSocket).




worker_pool_supervisor(FreeWorkers, Workers) ->
    receive
        {connection, Socket} when FreeWorkers =/= [] ->
            Pid = lists:nth(1, FreeWorkers),
            gen_tcp:controlling_process(Socket, Pid),
            Pid ! {do_work, Socket},
            NewFreeWorkers = lists:delete(Pid, FreeWorkers),
            NewWorkers = [Pid | Workers],
            worker_pool_supervisor(NewFreeWorkers, NewWorkers);

        {connection, Socket} ->
            %% no free workers, retry later
            self() ! {connection, Socket},
            worker_pool_supervisor(FreeWorkers, Workers);

        {worker_done, Pid} ->
            NewWorkers = lists:delete(Pid, Workers),
            NewFreeWorkers = [Pid | FreeWorkers],
            worker_pool_supervisor(NewFreeWorkers, NewWorkers);

        {status} ->
            io:format("Worker pool: ~p active, ~p free~n",
            [length(Workers), length(FreeWorkers)]),
            worker_pool_supervisor(FreeWorkers, Workers)
    end.


spawnworker() ->
    receive
        {do_work,Socket} ->
            request(Socket),
            spawnworker()
    end.


request(Socket) -> 
    Recv  = gen_tcp:recv(Socket,0),
    % //reads all available data
    case Recv of
        {ok,Str} -> 
            % Binary will be from erlang programmes if that's the intention
            HttpString = Str,
            Reply = http:parse_request(HttpString),
            io:format("~p served by",[self()]),
            reply(Reply,Socket),
            gen_tcp:close(Socket),
            worker_pool ! {worker_done,self()}
    end.



reply({{_,Paths,Queries,_},_,Body},Sender) ->
        io:format("~s",[Body]),
        io:format("~p",[Paths]),
        io:format("~p",[Queries]),

        case Paths of
            [[]|_] ->
                timer:sleep(40),
                io:format("~s",[http:ok("from server")]),
                gen_tcp:send(Sender, http:ok("from server"));
            _ ->
                Headers = "HTTP/1.1 200 OK\r\n" ++
        "Content-Type: application/octet-stream\r\n" ++
        "Content-Disposition: attachment ;\r\n" ++
        "Connection: close\r\n\r\n",
                % Headers = "HTTP/1.1 200 OK\r\n" ++
                % "Content-Type: text/html\r\n" ++
                % "Connection: close\r\n\r\n",
                FilePath = filename:join(Paths),
    % ["home","index.html"]
                gen_tcp:send(Sender, Headers),
                file:sendfile(FilePath,Sender)
        end.

