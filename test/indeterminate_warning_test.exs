defmodule IndeterminateWarningTest do
  use ExUnit.Case, async: true

  setup do
    {:ok, pid} =
      Postgrex.start_link(
        database: System.get_env("POSTGREX_TEST_DATABASE") || "postgrex_test",
        username: System.get_env("PGUSER") || "postgres",
        backoff_type: :stop
      )

    %{pid: pid}
  end

  test "a warning cannot become a successful command result", %{pid: pid} do
    assert {:ok, %Postgrex.Result{connection_id: before_warning}} =
             Postgrex.query(pid, "SELECT 1", [])

    assert_raise Postgrex.Error, ~r/WARNING 01000.*synchronous replication wait cancelled/, fn ->
      Postgrex.query(
        pid,
        "DO $$ BEGIN RAISE WARNING 'synchronous replication wait cancelled'; END $$",
        []
      )
    end

    assert {:ok, %Postgrex.Result{connection_id: after_warning, rows: [[1]]}} =
             Postgrex.query(pid, "SELECT 1", [])

    refute after_warning == before_warning
  end

  test "a notice remains a successful command result", %{pid: pid} do
    assert {:ok, %Postgrex.Result{messages: [%{severity: "NOTICE"}]}} =
             Postgrex.query(pid, "DO $$ BEGIN RAISE NOTICE 'ordinary notice'; END $$", [])
  end
end
