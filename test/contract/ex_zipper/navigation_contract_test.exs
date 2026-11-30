defmodule ExZipper.NavigationContractTest do
  use Covenant.Case, component: "ex_zipper.navigation", async: true

  alias ExZipper.Zipper
  import ExZipper.TestHelpers

  @tree [1, [], [2, 3, [4, 5]]]

  defp walk_to_end(zipper) do
    if Zipper.end?(zipper), do: zipper, else: walk_to_end(Zipper.next(zipper))
  end

  # A deterministic sweep of nested-list trees, including empty branches,
  # single children and deep nesting, so properties are checked over many
  # shapes instead of one pinned example.
  defp random_tree(0), do: :rand.uniform(100)

  defp random_tree(depth) do
    case :rand.uniform(4) do
      1 -> :rand.uniform(100)
      2 -> []
      _ -> for _ <- 1..:rand.uniform(4), do: random_tree(depth - 1)
    end
  end

  defp trees(count) do
    :rand.seed(:exsss, {1, 2, 3})
    for _ <- 1..count, do: [random_tree(4), random_tree(3)]
  end

  @moves [:down, :up, :left, :right, :leftmost, :rightmost, :next, :prev]

  defp random_walk(zipper, 0), do: zipper

  defp random_walk(zipper, steps) do
    move = Enum.random(@moves)

    moved =
      try do
        apply(Zipper, move, [zipper])
      rescue
        ExZipper.Error -> zipper
      end

    moved = if Zipper.end?(moved), do: Zipper.root(moved), else: moved
    random_walk(moved, steps - 1)
  end

  @tag obligation: "ex_zipper.navigation.I1"
  test "down/1 focuses the first child with the rest as right siblings" do
    down = @tree |> Zipper.list_zipper() |> Zipper.down()

    assert Zipper.node(down) == 1
    assert Zipper.lefts(down) == []
    assert Zipper.rights(down) == [[], [2, 3, [4, 5]]]
    assert Zipper.path(down) == [@tree]
  end

  @tag obligation: "ex_zipper.navigation.I1"
  test "down/1 raises on a leaf, an empty branch and at the end" do
    zipper = Zipper.list_zipper(@tree)
    leaf = Zipper.down(zipper)
    empty = Zipper.right(leaf)

    error = assert_zipper_error(:down_from_leaf, fn -> Zipper.down(leaf) end)
    assert error.focus == 1
    assert_zipper_error(:down_from_empty_branch, fn -> Zipper.down(empty) end)
    assert_zipper_error(:down_from_end, fn -> zipper |> walk_to_end() |> Zipper.down() end)
  end

  @tag obligation: "ex_zipper.navigation.I2"
  test "up/1 rebuilds the parent through make_node from its current children" do
    zipper =
      Zipper.zipper(
        &is_tuple/1,
        &Tuple.to_list/1,
        fn {tag, _old}, [_, kids] -> {tag, kids} end,
        {:parent, :old}
      )

    up = zipper |> Zipper.down() |> Zipper.right() |> Zipper.replace(:new) |> Zipper.up()

    assert Zipper.node(up) == {:parent, :new}
  end

  @tag obligation: "ex_zipper.navigation.I2"
  test "up/1 keeps sibling order and edits made below" do
    zipper = Zipper.list_zipper([:a, [:b, :c], :d])

    up = zipper |> Zipper.down() |> Zipper.right() |> Zipper.down() |> Zipper.right()
    up = up |> Zipper.replace(:C) |> Zipper.up()

    assert Zipper.node(up) == [:b, :C]
    assert Zipper.lefts(up) == [:a]
    assert Zipper.rights(up) == [:d]
  end

  @tag obligation: "ex_zipper.navigation.I2"
  test "up/1 raises at the root and at the end" do
    zipper = Zipper.list_zipper(@tree)

    assert_zipper_error(:up_from_root, fn -> Zipper.up(zipper) end)
    assert_zipper_error(:up_from_end, fn -> zipper |> walk_to_end() |> Zipper.up() end)
  end

  @tag obligation: "ex_zipper.navigation.I3"
  test "right/1 and left/1 move one sibling" do
    first = [:a, :b, :c] |> Zipper.list_zipper() |> Zipper.down()

    assert first |> Zipper.right() |> Zipper.node() == :b
    assert first |> Zipper.right() |> Zipper.right() |> Zipper.node() == :c
    assert first |> Zipper.right() |> Zipper.right() |> Zipper.left() |> Zipper.node() == :b
    assert first |> Zipper.right() |> Zipper.left() == first
  end

  @tag obligation: "ex_zipper.navigation.I3"
  test "right/1 and left/1 raise at the root, at the edge, and at the end" do
    zipper = Zipper.list_zipper(@tree)
    first = Zipper.down(zipper)
    last = Zipper.rightmost(first)
    ended = walk_to_end(zipper)

    assert_zipper_error(:right_from_root, fn -> Zipper.right(zipper) end)
    assert_zipper_error(:left_from_root, fn -> Zipper.left(zipper) end)
    assert_zipper_error(:right_from_rightmost, fn -> Zipper.right(last) end)
    assert_zipper_error(:left_from_leftmost, fn -> Zipper.left(first) end)
    assert_zipper_error(:right_from_end, fn -> Zipper.right(ended) end)
    assert_zipper_error(:left_from_end, fn -> Zipper.left(ended) end)
  end

  @tag obligation: "ex_zipper.navigation.I4"
  test "rightmost/1 and leftmost/1 move to the extreme sibling, keeping order" do
    second = [:a, :b, :c, :d] |> Zipper.list_zipper() |> Zipper.down() |> Zipper.right()

    last = Zipper.rightmost(second)
    assert Zipper.node(last) == :d
    assert Zipper.lefts(last) == [:a, :b, :c]
    assert Zipper.rightmost(last) == last

    first = Zipper.leftmost(second)
    assert Zipper.node(first) == :a
    assert Zipper.rights(first) == [:b, :c, :d]
    assert Zipper.leftmost(first) == first
  end

  @tag obligation: "ex_zipper.navigation.I4"
  test "rightmost/1 and leftmost/1 raise at the root and at the end" do
    zipper = Zipper.list_zipper(@tree)
    ended = walk_to_end(zipper)

    assert_zipper_error(:rightmost_from_root, fn -> Zipper.rightmost(zipper) end)
    assert_zipper_error(:leftmost_from_root, fn -> Zipper.leftmost(zipper) end)
    assert_zipper_error(:rightmost_from_end, fn -> Zipper.rightmost(ended) end)
    assert_zipper_error(:leftmost_from_end, fn -> Zipper.leftmost(ended) end)
  end

  @tag obligation: "ex_zipper.navigation.I5"
  test "next/1 visits every node in pre-order, leaves and empty branches included" do
    zipper = Zipper.list_zipper(@tree)

    visited =
      zipper
      |> Stream.iterate(&Zipper.next/1)
      |> Enum.take_while(&(not Zipper.end?(&1)))
      |> Enum.map(&Zipper.node/1)

    assert visited == [@tree, 1, [], [2, 3, [4, 5]], 2, 3, [4, 5], 4, 5]
  end

  @tag obligation: "ex_zipper.navigation.I5"
  test "next/1 climbs to the nearest ancestor with a right sibling" do
    five = [[[:a, :b]], :c] |> Zipper.list_zipper() |> Zipper.find(&(&1 == :b))

    assert five |> Zipper.next() |> Zipper.node() == :c
  end

  @tag obligation: "ex_zipper.navigation.I6"
  test "next/1 after the last node is the end, focused on the rebuilt root" do
    last = @tree |> Zipper.list_zipper() |> Zipper.find(&(&1 == 5)) |> Zipper.replace(50)
    ended = Zipper.next(last)

    assert Zipper.end?(ended)
    assert Zipper.node(ended) == [1, [], [2, 3, [4, 50]]]
  end

  @tag obligation: "ex_zipper.navigation.I6"
  test "every move at the end raises its own reason until root/1" do
    ended = @tree |> Zipper.list_zipper() |> walk_to_end()

    for {reason, move} <- [
          next_of_end: &Zipper.next/1,
          prev_of_end: &Zipper.prev/1,
          down_from_end: &Zipper.down/1,
          up_from_end: &Zipper.up/1,
          left_from_end: &Zipper.left/1,
          right_from_end: &Zipper.right/1,
          leftmost_from_end: &Zipper.leftmost/1,
          rightmost_from_end: &Zipper.rightmost/1
        ] do
      error = assert_zipper_error(reason, fn -> move.(ended) end)
      assert error.focus == @tree
    end

    assert ended |> Zipper.root() |> Zipper.next() |> Zipper.node() == 1
  end

  @tag obligation: "ex_zipper.navigation.I7"
  test "prev/1 retraces next/1 exactly, back to the root" do
    zipper = Zipper.list_zipper(@tree)
    last = Zipper.find(zipper, &(&1 == 5))

    backwards =
      last
      |> Stream.iterate(&Zipper.prev/1)
      |> Enum.take(9)
      |> Enum.map(&Zipper.node/1)

    assert backwards == Enum.reverse(Zipper.to_list(zipper))
  end

  @tag obligation: "ex_zipper.navigation.I7"
  test "prev/1 is a no-op at the root and raises at the end" do
    zipper = Zipper.list_zipper(@tree)

    assert Zipper.prev(zipper) == zipper
    assert_zipper_error(:prev_of_end, fn -> zipper |> walk_to_end() |> Zipper.prev() end)
  end

  @tag obligation: "ex_zipper.navigation.I7"
  test "prev/1 from a node whose left sibling is an empty branch stops on that branch" do
    after_empty = @tree |> Zipper.list_zipper() |> Zipper.down() |> Zipper.rightmost()

    assert after_empty |> Zipper.prev() |> Zipper.node() == []
  end

  @tag obligation: "ex_zipper.navigation.I8"
  test "any sequence of moves without edits leaves the tree unchanged" do
    for tree <- trees(200) do
      zipper = Zipper.list_zipper(tree)
      walked = random_walk(zipper, 25)

      assert walked |> Zipper.root() |> Zipper.node() == tree
    end
  end

  @tag obligation: ["ex_zipper.navigation.I5", "ex_zipper.navigation.I7"]
  test "over many tree shapes, prev/1 inverts next/1 and next/1 visits every node once" do
    for tree <- trees(200) do
      zipper = Zipper.list_zipper(tree)

      forward =
        zipper
        |> Stream.iterate(&Zipper.next/1)
        |> Enum.take_while(&(not Zipper.end?(&1)))

      assert length(forward) == count_nodes(tree)

      forward
      |> Enum.chunk_every(2, 1, :discard)
      |> Enum.each(fn [a, b] ->
        assert Zipper.node(Zipper.prev(b)) == Zipper.node(a)
        assert Zipper.path(Zipper.prev(b)) == Zipper.path(a)
      end)
    end
  end

  defp count_nodes(list) when is_list(list), do: 1 + Enum.sum(Enum.map(list, &count_nodes/1))
  defp count_nodes(_leaf), do: 1
end
