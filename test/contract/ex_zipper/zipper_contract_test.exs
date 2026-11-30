defmodule ExZipper.ZipperContractTest do
  use Covenant.Case, component: "ex_zipper.zipper", async: true

  alias ExZipper.Zipper
  import ExZipper.TestHelpers

  defmodule MapTree do
    @moduledoc false
    @behaviour ExZipper.Tree

    @impl true
    def branch?(node), do: is_map(node) and Map.has_key?(node, :kids)

    @impl true
    def children(%{kids: kids}), do: kids

    @impl true
    def make_node(node, kids), do: %{node | kids: kids}
  end

  defmodule NoMakeNodeTree do
    @moduledoc false
    def branch?(node), do: is_list(node)
    def children(node), do: node
  end

  @tree [1, [], [2, 3, [4, 5]]]

  defp walk_to_end(zipper) do
    if Zipper.end?(zipper), do: zipper, else: walk_to_end(Zipper.next(zipper))
  end

  @tag obligation: "ex_zipper.zipper.I1"
  test "zipper/4 starts at the root and answers with the functions given, in argument order" do
    is_branch = fn node -> is_tuple(node) end
    children = fn tuple -> Tuple.to_list(tuple) end
    make_node = fn _node, kids -> {:built, kids} end

    zipper = Zipper.zipper(is_branch, children, make_node, {:a, {:b, :c}})

    assert Zipper.node(zipper) == {:a, {:b, :c}}
    assert Zipper.path(zipper) == []
    refute Zipper.end?(zipper)
    assert Zipper.branch?(zipper)
    assert Zipper.children(zipper) == [:a, {:b, :c}]
    assert Zipper.make_node(zipper, :ignored, [:x, :y]) == {:built, [:x, :y]}
    refute zipper |> Zipper.down() |> Zipper.branch?()
  end

  @tag obligation: "ex_zipper.zipper.I2"
  test "new/2 behaves like zipper/4 built from the module's callbacks" do
    tree = %{v: :root, kids: [%{v: :a}, %{v: :b, kids: [%{v: :c}]}]}
    from_module = Zipper.new(MapTree, tree)

    from_functions =
      Zipper.zipper(&MapTree.branch?/1, &MapTree.children/1, &MapTree.make_node/2, tree)

    assert Zipper.to_list(from_module) == Zipper.to_list(from_functions)

    edited = fn z -> z |> Zipper.down() |> Zipper.right() |> Zipper.append_child(%{v: :d}) end

    assert from_module |> edited.() |> Zipper.root() |> Zipper.node() ==
             from_functions |> edited.() |> Zipper.root() |> Zipper.node()
  end

  @tag obligation: "ex_zipper.zipper.I2"
  test "new/2 does not check callbacks; a missing one raises on first use" do
    zipper = Zipper.new(NoMakeNodeTree, [1, 2])
    assert Zipper.node(zipper) == [1, 2]

    assert_raise UndefinedFunctionError, fn ->
      zipper |> Zipper.down() |> Zipper.up()
    end
  end

  @tag obligation: "ex_zipper.zipper.I14"
  test "new/2 raises FunctionClauseError at the call for a non-atom module" do
    for bad <- ["MapTree", ~c"MapTree", 42, %{}, [MapTree], {MapTree}] do
      error = assert_raise FunctionClauseError, fn -> Zipper.new(bad, [1, 2]) end
      assert {error.module, error.function, error.arity} == {ExZipper.Zipper, :new, 2}
    end
  end

  @tag obligation: "ex_zipper.zipper.I14"
  test "new/2 accepts any atom; the guard is the only argument check" do
    assert %Zipper{} = Zipper.new(MapTree, %{kids: []})
    assert %Zipper{} = Zipper.new(:not_a_loaded_module, :root)
  end

  @tag obligation: "ex_zipper.zipper.I15"
  test "list_zipper/1 raises FunctionClauseError at the call for a non-list" do
    for bad <- [1, :atom, "string", {1, 2}, %{}, nil] do
      error = assert_raise FunctionClauseError, fn -> Zipper.list_zipper(bad) end
      assert {error.module, error.function, error.arity} == {ExZipper.Zipper, :list_zipper, 1}
    end
  end

  @tag obligation: "ex_zipper.zipper.I15"
  test "list_zipper/1 accepts any list, including the empty list" do
    assert [] |> Zipper.list_zipper() |> Zipper.node() == []
    assert [1, [2]] |> Zipper.list_zipper() |> Zipper.node() == [1, [2]]
  end

  @tag obligation: "ex_zipper.zipper.I3"
  @tag mutation_blind: "ExZipper.Tree only declares callbacks; there is no runtime code to mutate"
  test "the Tree behaviour has exactly three required callbacks" do
    assert ExZipper.Tree.behaviour_info(:callbacks) |> Enum.sort() ==
             [branch?: 1, children: 1, make_node: 2]

    assert ExZipper.Tree.behaviour_info(:optional_callbacks) == []
  end

  @tag obligation: "ex_zipper.zipper.I4"
  test "list_zipper/1: lists are branches, their own children, and rebuilt from children" do
    zipper = Zipper.list_zipper(@tree)

    assert Zipper.branch?(zipper)
    assert Zipper.children(zipper) == @tree
    assert Zipper.make_node(zipper, [:old], [:new]) == [:new]
    refute zipper |> Zipper.down() |> Zipper.branch?()
    assert zipper |> Zipper.down() |> Zipper.right() |> Zipper.branch?()
    assert zipper |> Zipper.down() |> Zipper.right() |> Zipper.children() == []
  end

  @tag obligation: "ex_zipper.zipper.I5"
  test "node/1 returns the focus, and the root at the end of a walk" do
    zipper = Zipper.list_zipper(@tree)

    assert Zipper.node(zipper) == @tree
    assert zipper |> Zipper.down() |> Zipper.node() == 1
    assert zipper |> walk_to_end() |> Zipper.node() == @tree
  end

  @tag obligation: "ex_zipper.zipper.I6"
  test "root/1 returns to the root with edits applied, and is a no-op at the root" do
    zipper = Zipper.list_zipper(@tree)

    assert Zipper.root(zipper) == zipper

    deep = zipper |> Zipper.down() |> Zipper.rightmost() |> Zipper.down() |> Zipper.replace(:x)
    rooted = Zipper.root(deep)

    assert Zipper.node(rooted) == [1, [], [:x, 3, [4, 5]]]
    assert Zipper.path(rooted) == []
    refute Zipper.end?(rooted)
  end

  @tag obligation: "ex_zipper.zipper.I6"
  test "root/1 leaves the end of a walk so the zipper can move and edit again" do
    ended = @tree |> Zipper.list_zipper() |> walk_to_end()
    restarted = Zipper.root(ended)

    refute Zipper.end?(restarted)
    assert Zipper.node(restarted) == @tree

    assert restarted |> Zipper.down() |> Zipper.replace(0) |> Zipper.root() |> Zipper.node() ==
             [0, [], [2, 3, [4, 5]]]
  end

  @tag obligation: "ex_zipper.zipper.I7"
  test "lefts/1 and rights/1 list siblings in left-to-right order" do
    middle =
      [:a, :b, :c, :d, :e]
      |> Zipper.list_zipper()
      |> Zipper.down()
      |> Zipper.right()
      |> Zipper.right()

    assert Zipper.node(middle) == :c
    assert Zipper.lefts(middle) == [:a, :b]
    assert Zipper.rights(middle) == [:d, :e]

    first = middle |> Zipper.leftmost()
    assert Zipper.lefts(first) == []
    assert Zipper.rights(first) == [:b, :c, :d, :e]
  end

  @tag obligation: "ex_zipper.zipper.I7"
  test "lefts/1 and rights/1 raise at the root and at the end" do
    zipper = Zipper.list_zipper(@tree)
    ended = walk_to_end(zipper)

    assert_zipper_error(:lefts_of_root, fn -> Zipper.lefts(zipper) end)
    assert_zipper_error(:rights_of_root, fn -> Zipper.rights(zipper) end)
    assert_zipper_error(:lefts_of_end, fn -> Zipper.lefts(ended) end)
    assert_zipper_error(:rights_of_end, fn -> Zipper.rights(ended) end)
  end

  @tag obligation: "ex_zipper.zipper.I8"
  test "path/1 lists ancestors from the root down, excluding the focus" do
    zipper = Zipper.list_zipper(@tree)
    assert Zipper.path(zipper) == []

    four = zipper |> Zipper.find(&(&1 == 4))
    assert Zipper.path(four) == [@tree, [2, 3, [4, 5]], [4, 5]]

    assert_zipper_error(:path_of_end, fn -> zipper |> walk_to_end() |> Zipper.path() end)
  end

  @tag obligation: "ex_zipper.zipper.I9"
  test "branch?/1 is true for empty branches; children/1 raises on leaves" do
    zipper = Zipper.list_zipper(@tree)
    empty = zipper |> Zipper.down() |> Zipper.right()
    leaf = Zipper.down(zipper)

    assert Zipper.branch?(empty)
    assert Zipper.children(empty) == []
    refute Zipper.branch?(leaf)
    assert_zipper_error(:children_of_leaf, fn -> Zipper.children(leaf) end)
  end

  @tag obligation: "ex_zipper.zipper.I9"
  test "branch?/1 and children/1 work at the end of a walk" do
    ended = @tree |> Zipper.list_zipper() |> walk_to_end()

    assert Zipper.branch?(ended)
    assert Zipper.children(ended) == @tree
  end

  @tag obligation: "ex_zipper.zipper.I10"
  test "make_node/3 returns the tree function's result without changing the zipper" do
    zipper = Zipper.new(MapTree, %{v: :root, kids: []})

    assert Zipper.make_node(zipper, %{v: :x, kids: [:old]}, [:a, :b]) ==
             %{v: :x, kids: [:a, :b]}

    assert Zipper.node(zipper) == %{v: :root, kids: []}
  end

  @tag obligation: "ex_zipper.zipper.I11"
  test "end?/1 is true only after the walk passes the last node" do
    zipper = Zipper.list_zipper(@tree)
    last = zipper |> Zipper.find(&(&1 == 5))

    refute Zipper.end?(zipper)
    refute Zipper.end?(last)
    assert last |> Zipper.next() |> Zipper.end?()
    refute zipper |> walk_to_end() |> Zipper.root() |> Zipper.end?()
  end

  @tag obligation: "ex_zipper.zipper.I12"
  test "to_list/1 lists every node in pre-order from the root" do
    assert @tree |> Zipper.list_zipper() |> Zipper.to_list() ==
             [@tree, 1, [], [2, 3, [4, 5]], 2, 3, [4, 5], 4, 5]
  end

  @tag obligation: "ex_zipper.zipper.I12"
  test "to_list/1 walks from the focus to the end, and is empty at the end" do
    zipper = Zipper.list_zipper(@tree)

    assert zipper |> Zipper.find(&(&1 == 3)) |> Zipper.to_list() == [3, [4, 5], 4, 5]
    assert zipper |> walk_to_end() |> Zipper.to_list() == []
  end

  @tag obligation: "ex_zipper.zipper.I12"
  test "to_list/1 handles a root that is a leaf or an empty branch" do
    assert [] |> Zipper.list_zipper() |> Zipper.to_list() == [[]]

    leaf_root = Zipper.zipper(&is_list/1, & &1, fn _, c -> c end, :leaf)
    assert Zipper.to_list(leaf_root) == [:leaf]
  end

  @tag obligation: "ex_zipper.zipper.I13"
  test "operations never change the zipper they are given" do
    zipper = Zipper.list_zipper(@tree)
    down = Zipper.down(zipper)

    _ = down |> Zipper.replace(:x) |> Zipper.insert_right(:y) |> Zipper.root()
    _ = Zipper.map(zipper, fn _ -> :gone end)
    _ = Zipper.remove(down)

    assert Zipper.node(zipper) == @tree
    assert Zipper.node(down) == 1
    assert down |> Zipper.root() |> Zipper.node() == @tree
  end
end
