-module(test).
-export([run/0]).

% erl -sname sweden -connect_all false

run() ->
    io:format("Setting up 5-router network...~n"),
    setup_network().


setup_network() ->
    %% 5 city routers
    router:start(r1,stockholm),
    R1 = whereis(r1),
    router:start(r2,lund),
    R2 = whereis(r2),
    router:start(r3,malmo),
    R3 = whereis(r3),
    router:start(r4,lapland),
    R4 = whereis(r4),
    router:start(r5,gothenberg),
    R5 = whereis(r5),
    io:format("5 routers running"),

    %% RING CONNECTIVITY
R1 ! {add, gothenberg , {r5,'sweden@SINGs-MacBook-Air'}},  % stockholm -> gothenberg
R2 ! {add, stockholm , {r1,'sweden@SINGs-MacBook-Air'}},   % lund -> stockholm
R3 ! {add, lund , {r2,'sweden@SINGs-MacBook-Air'}},        % malmo -> lund
R4 ! {add, malmo , {r3,'sweden@SINGs-MacBook-Air'}},       % lapland -> malmo
R5 ! {add, lapland , {r4,'sweden@SINGs-MacBook-Air'}},     % gothenberg -> lapland
 


    % broadcast links so that tables can be formed for routing
     
    R1 ! broadcast ,
    timer:sleep(1000),
    R2 ! broadcast ,
    timer:sleep(1000),
    R3 ! broadcast ,
    timer:sleep(1000),
    R4 ! broadcast ,
    timer:sleep(1000),
    R5 ! broadcast ,
    timer:sleep(1000),
    % //NOW R1 will get a full image of the network

    %% Example: send a message from r1 to r4
    R1 ! {send, lapland, "hello from r1"},
    timer:sleep(1000).

