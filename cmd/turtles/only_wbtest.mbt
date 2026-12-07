///|
test "select_only keeps the named mutants in discovery order" {
  let base : Mutation = {
    path: "a.mbt",
    start: 0,
    end: 5,
    line: 1,
    column: 1,
    group: Literal,
    original: "first",
    replacement: "x",
    visibility: Private,
  }
  let mutations = [
    base,
    { ..base, start: 6, end: 12, },
    { ..base, start: 3, end: 8, },
  ]
  let ids = mutations.map(mutation_id)
  let picked = select_only(mutations, [ids[2], ids[0]])
  assert_true(picked == [mutations[0], mutations[2]])
  assert_true(select_only(mutations, []).is_empty())
}

///|
test "select_only fails on an id it does not find, naming it" {
  let base : Mutation = {
    path: "a.mbt",
    start: 0,
    end: 5,
    line: 1,
    column: 1,
    group: Literal,
    original: "first",
    replacement: "x",
    visibility: Private,
  }
  let error = Ok(select_only([base], [mutation_id(base), "m-ffff"])) catch {
    e => Err("\{e}")
  }
  guard error is Err(message) else { fail("it selected an unknown id") }
  assert_true(message.contains("m-ffff"), msg=message)
  assert_true(!message.contains(mutation_id(base)), msg=message)
}
