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

///|
async test "execute_with_config runs only the mutants --only names" {
  let temp = @fs.tmpdir(prefix="turtles-only-test")
  @async.with_task_group(group => {
    group.add_defer(() => @fs.rmdir(temp, recursive=true))
    let module_dir = path_join(temp, "module")
    @fs.mkdir(module_dir, recursive=true)
    write_order_fixture(module_dir)
    let discovered = discover_mutations(
      module_dir,
      None,
      load_project_config(module_dir),
      [],
      [],
    )
    assert_true(discovered.length() > 1)
    let id = mutation_id(discovered[0])
    let report = path_join(temp, "report.json")
    let config : Config = {
      dir: module_dir,
      target: None,
      timeout_ms: 120000,
      jobs: 1,
      fail_under: None,
      list: false,
      file_filter: None,
      in_diff: None,
      only: Some([id]),
      json_report: Some(report),
      timeout_multiplier: None,
      iterate: false,
      output_dir: Some(path_join(temp, "out")),
      affected: false,
      operators: None,
      emit_regressions: false,
      emit_properties: false,
      pbt_witness: false,
      pbt_amplify: None,
    }
    let _ = execute_with_config(config)
    let text = @fs.read_file(report).text()
    let json = @json.parse(text)
    guard json is { "mutants": [{ "id": String(got), .. }], .. } else {
      fail("the report holds other than one mutant: \{text}")
    }
    assert_eq(got, id)
    // An unknown id stops the run before the baseline: no report is written.
    let missing = path_join(temp, "missing.json")
    let refused = Ok(
      execute_with_config({
        ..config,
        only: Some(["m-0000000000000000"]),
        json_report: Some(missing),
      }),
    ) catch {
      _ => Err(())
    }
    assert_true(refused is Err(_))
    assert_true(!@fs.exists(missing))
  })
}
