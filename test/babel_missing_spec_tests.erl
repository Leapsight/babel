-module(babel_missing_spec_tests).

-include_lib("eunit/include/eunit.hrl").

%% A Riak map may hold a field its reader's type spec does not name: a
%% field another version of the application wrote. By default reading it
%% fails with {missing_spec, Key}; with missing_spec => ignore the field is
%% left out of the babel map, at any depth, and the rest is read.

spec() ->
    #{<<"name">> => {register, binary},
      <<"conditions">> => {map, #{<<"speed">> => {map, #{<<"limit">> => {register, integer}}}}}}.

%% A stored document with a top-level field and a nested one the spec lacks.
values() ->
    orddict:from_list(
      [{{<<"name">>, register}, <<"a1">>},
       {{<<"extra">>, register}, <<"x">>},
       {{<<"conditions">>, map},
        orddict:from_list([{{<<"speed">>, map}, [{{<<"limit">>, register}, <<"80">>}]},
                           {{<<"maintenance">>, map}, [{{<<"every_km">>, register}, <<"5">>}]}])}]).

default_is_error_test() ->
    ?assertError({missing_spec, _}, babel_map:from_riak_map(values(), spec())),
    ?assertError({missing_spec, _}, babel_map:from_riak_map(values(), spec(), #{})).

ignore_leaves_unknown_fields_out_at_any_depth_test() ->
    M = babel_map:from_riak_map(values(), spec(), #{missing_spec => ignore}),
    ?assertEqual(#{<<"name">> => <<"a1">>,
                   <<"conditions">> => #{<<"speed">> => #{<<"limit">> => 80}}},
                 babel_map:value(M)).

ignore_still_reads_a_known_field_of_another_type_as_an_error_test() ->
    Bad = orddict:store({<<"name">>, set}, [<<"a">>], orddict:erase({<<"name">>, register}, values())),
    ?assertError({datatype_mismatch, register, set},
                 babel_map:from_riak_map(Bad, spec(), #{missing_spec => ignore})).

%% babel:get/4 takes the option and reads the fetched map with it.
get_takes_missing_spec_test_() ->
    {setup,
     fun() ->
         ok = meck:new(riak_pool, [passthrough, no_link]),
         ok = meck:new(riakc_pb_socket, [passthrough, no_link]),
         ok = meck:expect(riak_pool, execute, fun(_Pool, Fun, _Opts) -> {ok, Fun(self())} end),
         ok = meck:expect(riakc_pb_socket, fetch_type,
                          fun(_Pid, _TB, _Key, _RiakOpts) -> {ok, riakc_map:new(values(), undefined)} end)
     end,
     fun(_) -> meck:unload([riak_pool, riakc_pb_socket]) end,
     [?_assertMatch(#{<<"conditions">> := #{<<"speed">> := #{<<"limit">> := 80}}},
                    begin
                        {ok, M} = babel:get({<<"t">>, <<"b">>}, <<"k">>, spec(),
                                            #{connection_pool => p, missing_spec => ignore}),
                        babel_map:value(M)
                    end),
      ?_assertError({missing_spec, _},
                    babel:get({<<"t">>, <<"b">>}, <<"k">>, spec(), #{connection_pool => p})),
      ?_test(?assertEqual(refused, get_refused(#{connection_pool => p, missing_spec => sometimes})))]}.

get_refused(Opts) ->
    try babel:get({<<"t">>, <<"b">>}, <<"k">>, spec(), Opts) of
        _ -> accepted
    catch error:_ -> refused
    end.
