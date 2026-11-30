defmodule ExZipper.TraversalContractTest do
  use Covenant.Case, component: "ex_zipper.traversal", async: true

  alias ExZipper.Zipper
  import ExZipper.TestHelpers

  @tree [1, [], [2, 3, [4, 5]]]

  defp walk_to_end(zipper) do
    if Zipper.end?(zipper), do: zipper, else: walk_to_end(Zipper.next(zipper))
  end

  defp scale(n) when is_integer(n), do: n * 10
  defp scale(list), do: list

  @tag obligation: "ex_zipper.traversal.I1"
  test "find/2 returns a zipper on the first match in walk order" do
    zipper = Zipper.list_zipper(@tree)
    found = Zipper.find(zipper, &(is_integer(&1) and &1 > 2))

    assert Zipper.node(found) == 3
    assert Zipper.path(found) == [@tree, [2, 3, [4, 5]]]
  end

  @tag obligation: "ex_zipper.traversal.I1"
  test "find/2 checks the focus first and never looks before it" do
    zipper = Zipper.list_zipper(@tree)
    three = Zipper.find(zipper, &(&1 == 3))

    assert Zipper.find(three, &(&1 == 3)) == three
    assert Zipper.find(three, &(&1 == 1)) == nil
    assert three |> Zipper.next() |> Zipper.find(&is_integer/1) |> Zipper.node() == 4
  end

  @tag obligation: "ex_zipper.traversal.I1"
  test "find/2 accepts any truthy value and returns nil on no match or at the end" do
    zipper = Zipper.list_zipper(@tree)

    assert zipper |> Zipper.find(&(&1 == 2 && :yes)) |> Zipper.node() == 2
    assert Zipper.find(zipper, fn _ -> nil end) == nil
    assert Zipper.find(zipper, fn _ -> false end) == nil
    assert zipper |> walk_to_end() |> Zipper.find(fn _ -> true end) == nil
  end

  @tag obligation: "ex_zipper.traversal.I2"
  test "find_all/2 returns a zipper per match, in walk order" do
    zipper = Zipper.list_zipper(@tree)

    assert zipper |> Zipper.find_all(&is_integer/1) |> Enum.map(&Zipper.node/1) ==
             [1, 2, 3, 4, 5]

    assert zipper |> Zipper.find_all(&is_list/1) |> Enum.map(&Zipper.node/1) ==
             [@tree, [], [2, 3, [4, 5]], [4, 5]]

    assert Zipper.find_all(zipper, &(&1 == :missing)) == []
  end

  @tag obligation: "ex_zipper.traversal.I2"
  test "find_all/2 starts at the focus and accepts truthy values" do
    three = @tree |> Zipper.list_zipper() |> Zipper.find(&(&1 == 3))

    assert three |> Zipper.find_all(&(is_integer(&1) && &1)) |> Enum.map(&Zipper.node/1) ==
             [3, 4, 5]
  end

  @tag obligation: "ex_zipper.traversal.I2"
  test "the zippers find_all/2 returns are independent snapshots" do
    [one, two | _] = @tree |> Zipper.list_zipper() |> Zipper.find_all(&is_integer/1)

    edited_one = one |> Zipper.replace(:one) |> Zipper.root() |> Zipper.node()
    edited_two = two |> Zipper.replace(:two) |> Zipper.root() |> Zipper.node()

    assert edited_one == [:one, [], [2, 3, [4, 5]]]
    assert edited_two == [1, [], [:two, 3, [4, 5]]]
  end

  @tag obligation: "ex_zipper.traversal.I3"
  test "map/2 replaces every node and returns the rebuilt root, not at the end" do
    mapped = @tree |> Zipper.list_zipper() |> Zipper.map(&scale/1)

    assert Zipper.node(mapped) == [10, [], [20, 30, [40, 50]]]
    assert Zipper.path(mapped) == []
    refute Zipper.end?(mapped)
  end

  @tag obligation: "ex_zipper.traversal.I3"
  test "map/2 calls fun exactly once per visited node" do
    zipper = Zipper.list_zipper(@tree)
    parent = self()

    Zipper.map(zipper, fn node ->
      send(parent, {:visited, node})
      node
    end)

    visits = for _ <- Zipper.to_list(zipper), do: assert_received({:visited, _})
    assert length(visits) == 9
    refute_received {:visited, _}
  end

  @tag obligation: "ex_zipper.traversal.I3"
  test "map/2 leaves nodes before the focus alone" do
    mapped = @tree |> Zipper.list_zipper() |> Zipper.find(&(&1 == 3)) |> Zipper.map(&scale/1)

    assert Zipper.node(mapped) == [1, [], [2, 30, [40, 50]]]
    assert Zipper.path(mapped) == []
  end

  @tag obligation: "ex_zipper.traversal.I3"
  test "map/2 raises at the end, with the root as the focus" do
    ended = @tree |> Zipper.list_zipper() |> walk_to_end()

    error = assert_zipper_error(:map_end, fn -> Zipper.map(ended, & &1) end)
    assert error.focus == @tree
  end

  @tag obligation: "ex_zipper.traversal.I4"
  test "map/2 updates a branch before visiting its children" do
    mapped =
      @tree
      |> Zipper.list_zipper()
      |> Zipper.map(fn
        n when is_integer(n) -> n * 10
        list -> Enum.reverse(list)
      end)

    assert Zipper.node(mapped) == [[[50, 40], 30, 20], [], 10]
  end

  @tag obligation: "ex_zipper.traversal.I4"
  test "map/2 descends into the children fun returns, not the original ones" do
    parent = self()

    @tree
    |> Zipper.list_zipper()
    |> Zipper.map(fn
      [1 | _] -> [:replaced]
      node -> tap(node, &send(parent, {:visited, &1}))
    end)

    assert_received {:visited, :replaced}
    refute_received {:visited, 1}
    refute_received {:visited, 2}
  end
end
