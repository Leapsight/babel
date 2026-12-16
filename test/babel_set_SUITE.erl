-module(babel_set_SUITE).
-include_lib("common_test/include/ct.hrl").
-include_lib("stdlib/include/assert.hrl").

-compile(export_all).
-compile([nowarn_export_all, export_all]).


all() ->
    [
        set_elements,
        add_element,
        add_elements,
        del_element,
        del_elements,
        add_then_del_removes_element,
        del_then_add_keeps_element,
        size_follows_value
    ].



init_per_suite(Config) ->
    ok = common:setup(),
    meck:unload(),
    Config.

end_per_suite(Config) ->
    meck:unload(),
    {save_config, Config}.

set_elements(_) ->
    S0 = babel_set:new([1, 2, 3], integer),
    ?assertEqual([1, 2, 3], babel_set:value(S0)),
    S1 = babel_set:set_elements([2], S0),
    ?assertEqual([2], babel_set:value(S1)).

add_element(_) ->
    S0 = babel_set:new([1, 3], integer),
    ?assertEqual(
        [1, 2, 3],
        babel_set:value(babel_set:add_element(2, S0))
    ).

add_elements(_) ->
    S0 = babel_set:new([3], integer),
    ?assertEqual(
        [1, 2, 3],
        babel_set:value(babel_set:add_elements([2, 1], S0))
    ).

del_element(_) ->
    S0 = babel_set:new([1, 2, 3], integer),
    ?assertException(throw, context_required, babel_set:del_element(2, S0)),
    S1 = babel_set:set_context(<<>>, S0),
    ?assertEqual([1, 3], babel_set:value(babel_set:del_element(2, S1))).

del_elements(_) ->
    S0 = babel_set:new([1, 2, 3], integer),
    ?assertException(throw, context_required, babel_set:del_elements([2], S0)),
    S1 = babel_set:set_context(<<>>, S0),
    ?assertEqual([2], babel_set:value(babel_set:del_elements([1, 3], S1))).


%% A stored set {1, 3}, as read from Riak, with a context.
stored() ->
    babel_set:set_context(
        <<"ctx">>, babel_set:from_riak_set([<<"1">>, <<"3">>], integer)
    ).

add_then_del_removes_element(_) ->
    S = babel_set:del_element(2, babel_set:add_element(2, stored())),
    ?assertEqual([1, 3], babel_set:value(S)),
    ?assertNot(babel_set:is_element(2, S)),
    ?assertEqual(2, babel_set:size(S)),
    {_, Op, _} = babel_set:to_riak_op(S, integer),
    ?assertNot(lists:member(<<"2">>, adds(Op))).

del_then_add_keeps_element(_) ->
    S = babel_set:add_element(1, babel_set:del_element(1, stored())),
    ?assertEqual([1, 3], babel_set:value(S)),
    ?assert(babel_set:is_element(1, S)),
    ?assertEqual(2, babel_set:size(S)),
    ?assertNot(lists:member(<<"1">>, removes(babel_set:to_riak_op(S, integer)))).

size_follows_value(_) ->
    S0 = stored(),
    S1 = babel_set:add_elements([1, 2], S0),
    ?assertEqual(length(babel_set:value(S1)), babel_set:size(S1)),
    S2 = babel_set:del_elements([2, 3], S1),
    ?assertEqual(length(babel_set:value(S2)), babel_set:size(S2)),
    S3 = babel_set:add_elements([3], S2),
    ?assertEqual([1, 3], babel_set:value(S3)),
    ?assertEqual(2, babel_set:size(S3)).

adds({add_all, L}) -> L;
adds({update, Ops}) -> lists:append([L || {add_all, L} <- Ops]);
adds(_) -> [].

removes(undefined) -> [];
removes({_, {remove_all, L}, _}) -> L;
removes({_, {update, Ops}, _}) -> lists:append([L || {remove_all, L} <- Ops]);
removes(_) -> [].
