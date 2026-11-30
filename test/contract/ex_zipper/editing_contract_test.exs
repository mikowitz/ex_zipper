defmodule ExZipper.EditingContractTest do
  use Covenant.Case, component: "ex_zipper.editing", async: true

  alias ExZipper.Zipper
  import ExZipper.TestHelpers

  @tree [1, [], [2, 3, [4, 5]]]

  defp walk_to_end(zipper) do
    if Zipper.end?(zipper), do: zipper, else: walk_to_end(Zipper.next(zipper))
  end

  defp tree_of(zipper), do: zipper |> Zipper.root() |> Zipper.node()

  @tag obligation: "ex_zipper.editing.I1"
  test "replace/2 and edit/2 change the focus without moving it" do
    two = @tree |> Zipper.list_zipper() |> Zipper.find(&(&1 == 2))

    replaced = Zipper.replace(two, :two)
    assert Zipper.node(replaced) == :two
    assert Zipper.path(replaced) == Zipper.path(two)

    edited = Zipper.edit(two, &(&1 * 10))
    assert Zipper.node(edited) == 20
    assert Zipper.path(edited) == Zipper.path(two)
  end

  @tag obligation: "ex_zipper.editing.I1"
  test "replace/2 and edit/2 work at the root and raise at the end" do
    zipper = Zipper.list_zipper(@tree)

    assert zipper |> Zipper.replace([:new]) |> Zipper.node() == [:new]
    assert zipper |> Zipper.edit(&Enum.reverse/1) |> Zipper.node() == Enum.reverse(@tree)

    ended = walk_to_end(zipper)
    assert_zipper_error(:replace_end, fn -> Zipper.replace(ended, :x) end)
    assert_zipper_error(:edit_end, fn -> Zipper.edit(ended, & &1) end)
  end

  @tag obligation: "ex_zipper.editing.I2"
  test "insert_left/2 and insert_right/2 add an adjacent sibling, keeping the focus" do
    middle = [:a, :b, :c] |> Zipper.list_zipper() |> Zipper.down() |> Zipper.right()

    left = Zipper.insert_left(middle, :x)
    assert Zipper.node(left) == :b
    assert Zipper.lefts(left) == [:a, :x]
    assert Zipper.rights(left) == [:c]
    assert tree_of(left) == [:a, :x, :b, :c]

    right = Zipper.insert_right(middle, :y)
    assert Zipper.node(right) == :b
    assert Zipper.lefts(right) == [:a]
    assert Zipper.rights(right) == [:y, :c]
    assert tree_of(right) == [:a, :b, :y, :c]
  end

  @tag obligation: "ex_zipper.editing.I2"
  test "insert_left/2 and insert_right/2 raise at the root and at the end" do
    zipper = Zipper.list_zipper(@tree)
    ended = walk_to_end(zipper)

    assert_zipper_error(:insert_left_of_root, fn -> Zipper.insert_left(zipper, 0) end)
    assert_zipper_error(:insert_right_of_root, fn -> Zipper.insert_right(zipper, 0) end)
    assert_zipper_error(:insert_left_of_end, fn -> Zipper.insert_left(ended, 0) end)
    assert_zipper_error(:insert_right_of_end, fn -> Zipper.insert_right(ended, 0) end)
  end

  @tag obligation: "ex_zipper.editing.I3"
  test "insert_child/2 prepends and append_child/2 appends, focus stays on the branch" do
    branch = @tree |> Zipper.list_zipper() |> Zipper.down() |> Zipper.rightmost()

    inserted = Zipper.insert_child(branch, :first)
    assert Zipper.node(inserted) == [:first, 2, 3, [4, 5]]
    assert Zipper.path(inserted) == Zipper.path(branch)

    appended = Zipper.append_child(branch, :last)
    assert Zipper.node(appended) == [2, 3, [4, 5], :last]
    assert Zipper.path(appended) == Zipper.path(branch)
  end

  @tag obligation: "ex_zipper.editing.I3"
  test "an empty branch accepts a child" do
    empty = @tree |> Zipper.list_zipper() |> Zipper.down() |> Zipper.right()

    assert empty |> Zipper.insert_child(:x) |> Zipper.node() == [:x]
    assert empty |> Zipper.append_child(:x) |> Zipper.node() == [:x]
  end

  @tag obligation: "ex_zipper.editing.I3"
  test "insert_child/2 and append_child/2 rebuild the branch through make_node" do
    zipper =
      Zipper.zipper(
        &is_map/1,
        & &1.kids,
        fn node, kids -> %{node | kids: kids} end,
        %{name: :root, kids: [:a]}
      )

    assert zipper |> Zipper.insert_child(:z) |> Zipper.node() == %{name: :root, kids: [:z, :a]}
    assert zipper |> Zipper.append_child(:z) |> Zipper.node() == %{name: :root, kids: [:a, :z]}
  end

  @tag obligation: "ex_zipper.editing.I3"
  test "insert_child/2 and append_child/2 raise on a leaf and at the end" do
    zipper = Zipper.list_zipper(@tree)
    leaf = Zipper.down(zipper)
    ended = walk_to_end(zipper)

    assert_zipper_error(:insert_child_of_leaf, fn -> Zipper.insert_child(leaf, 0) end)
    assert_zipper_error(:append_child_of_leaf, fn -> Zipper.append_child(leaf, 0) end)
    assert_zipper_error(:insert_child_of_end, fn -> Zipper.insert_child(ended, 0) end)
    assert_zipper_error(:append_child_of_end, fn -> Zipper.append_child(ended, 0) end)
  end

  @tag obligation: "ex_zipper.editing.I4"
  test "remove/1 with no left sibling focuses the parent without the removed node" do
    removed = @tree |> Zipper.list_zipper() |> Zipper.down() |> Zipper.remove()

    assert Zipper.node(removed) == [[], [2, 3, [4, 5]]]
    assert Zipper.path(removed) == []
    assert tree_of(removed) == [[], [2, 3, [4, 5]]]
  end

  @tag obligation: "ex_zipper.editing.I4"
  test "remove/1 focuses the deepest rightmost descendant of a branch left sibling" do
    removed =
      [1, [2, [3, 4]], 5] |> Zipper.list_zipper() |> Zipper.find(&(&1 == 5)) |> Zipper.remove()

    assert Zipper.node(removed) == 4
    assert tree_of(removed) == [1, [2, [3, 4]]]
  end

  @tag obligation: "ex_zipper.editing.I4"
  test "remove/1 focuses a left sibling that is a leaf or an empty branch" do
    after_empty = @tree |> Zipper.list_zipper() |> Zipper.down() |> Zipper.rightmost()
    assert after_empty |> Zipper.remove() |> Zipper.node() == []

    after_leaf = [:a, :b] |> Zipper.list_zipper() |> Zipper.down() |> Zipper.right()
    assert after_leaf |> Zipper.remove() |> Zipper.node() == :a
  end

  @tag obligation: "ex_zipper.editing.I4"
  test "remove/1 lands where prev/1 would, over every non-root node" do
    zipper = Zipper.list_zipper([1, [2, [3, [], 4]], [], [5, [6]], 7])

    zipper
    |> Zipper.find_all(fn _ -> true end)
    |> Enum.reject(&(Zipper.path(&1) == []))
    |> Enum.each(fn z ->
      prev = Zipper.prev(z)
      removed = Zipper.remove(z)

      if Zipper.lefts(z) == [] do
        # The parent is the previous node; it is focused without the child.
        assert Zipper.path(removed) == Zipper.path(prev)
      else
        assert Zipper.node(removed) == Zipper.node(prev)
        assert Zipper.path(removed) == Zipper.path(prev)
      end
    end)
  end

  @tag obligation: "ex_zipper.editing.I4"
  test "remove/1 raises at the root and at the end" do
    zipper = Zipper.list_zipper(@tree)

    assert_zipper_error(:remove_root, fn -> Zipper.remove(zipper) end)
    assert_zipper_error(:remove_end, fn -> zipper |> walk_to_end() |> Zipper.remove() end)
  end

  @tag obligation: "ex_zipper.editing.I5"
  test "every edit reaches the root, with the rest of the tree unchanged" do
    four = @tree |> Zipper.list_zipper() |> Zipper.find(&(&1 == 4))

    assert four |> Zipper.replace(:x) |> tree_of() == [1, [], [2, 3, [:x, 5]]]
    assert four |> Zipper.edit(&(&1 + 1)) |> tree_of() == [1, [], [2, 3, [5, 5]]]
    assert four |> Zipper.insert_left(:l) |> tree_of() == [1, [], [2, 3, [:l, 4, 5]]]
    assert four |> Zipper.insert_right(:r) |> tree_of() == [1, [], [2, 3, [4, :r, 5]]]

    assert four |> Zipper.up() |> Zipper.insert_child(:c) |> tree_of() == [
             1,
             [],
             [2, 3, [:c, 4, 5]]
           ]

    assert four |> Zipper.up() |> Zipper.append_child(:c) |> tree_of() == [
             1,
             [],
             [2, 3, [4, 5, :c]]
           ]

    assert four |> Zipper.remove() |> tree_of() == [1, [], [2, 3, [5]]]
  end

  @tag obligation: "ex_zipper.editing.I5"
  test "edits are rebuilt through the zipper's own make_node, keeping other fields" do
    tree = %{name: :root, kids: [%{name: :a, kids: [:leaf]}, %{name: :b, kids: []}]}

    zipper =
      Zipper.zipper(
        &is_map/1,
        & &1.kids,
        fn node, kids -> %{node | kids: kids} end,
        tree
      )

    rebuilt = zipper |> Zipper.down() |> Zipper.down() |> Zipper.replace(:edited) |> tree_of()

    assert rebuilt == %{name: :root, kids: [%{name: :a, kids: [:edited]}, %{name: :b, kids: []}]}
  end
end
