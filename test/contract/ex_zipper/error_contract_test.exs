defmodule ExZipper.ErrorContractTest do
  use Covenant.Case, component: "ex_zipper.error", async: true

  alias ExZipper.Zipper
  import ExZipper.TestHelpers

  @tree [1, [], [2, 3, [4, 5]]]

  @reasons [
    :down_from_leaf,
    :down_from_empty_branch,
    :up_from_root,
    :right_from_root,
    :right_from_rightmost,
    :left_from_root,
    :left_from_leftmost,
    :rightmost_from_root,
    :leftmost_from_root,
    :prev_of_end,
    :next_of_end,
    :lefts_of_root,
    :rights_of_root,
    :children_of_leaf,
    :insert_left_of_root,
    :insert_right_of_root,
    :insert_child_of_leaf,
    :append_child_of_leaf,
    :append_child_of_end,
    :remove_root,
    :down_from_end,
    :up_from_end,
    :right_from_end,
    :left_from_end,
    :lefts_of_end,
    :rights_of_end,
    :insert_left_of_end,
    :insert_right_of_end,
    :insert_child_of_end,
    :path_of_end,
    :rightmost_from_end,
    :leftmost_from_end,
    :remove_end,
    :replace_end,
    :edit_end,
    :map_end
  ]

  defp walk_to_end(zipper) do
    if Zipper.end?(zipper), do: zipper, else: walk_to_end(Zipper.next(zipper))
  end

  # Every documented failure, triggered through the public API.
  defp failures do
    root = Zipper.list_zipper(@tree)
    leaf = Zipper.down(root)
    empty = Zipper.right(leaf)
    last = Zipper.rightmost(leaf)
    ended = walk_to_end(root)

    [
      down_from_leaf: {leaf, &Zipper.down/1},
      down_from_empty_branch: {empty, &Zipper.down/1},
      up_from_root: {root, &Zipper.up/1},
      right_from_root: {root, &Zipper.right/1},
      right_from_rightmost: {last, &Zipper.right/1},
      left_from_root: {root, &Zipper.left/1},
      left_from_leftmost: {leaf, &Zipper.left/1},
      rightmost_from_root: {root, &Zipper.rightmost/1},
      leftmost_from_root: {root, &Zipper.leftmost/1},
      prev_of_end: {ended, &Zipper.prev/1},
      next_of_end: {ended, &Zipper.next/1},
      lefts_of_root: {root, &Zipper.lefts/1},
      rights_of_root: {root, &Zipper.rights/1},
      children_of_leaf: {leaf, &Zipper.children/1},
      insert_left_of_root: {root, &Zipper.insert_left(&1, 0)},
      insert_right_of_root: {root, &Zipper.insert_right(&1, 0)},
      insert_child_of_leaf: {leaf, &Zipper.insert_child(&1, 0)},
      append_child_of_leaf: {leaf, &Zipper.append_child(&1, 0)},
      append_child_of_end: {ended, &Zipper.append_child(&1, 0)},
      remove_root: {root, &Zipper.remove/1},
      down_from_end: {ended, &Zipper.down/1},
      up_from_end: {ended, &Zipper.up/1},
      right_from_end: {ended, &Zipper.right/1},
      left_from_end: {ended, &Zipper.left/1},
      lefts_of_end: {ended, &Zipper.lefts/1},
      rights_of_end: {ended, &Zipper.rights/1},
      insert_left_of_end: {ended, &Zipper.insert_left(&1, 0)},
      insert_right_of_end: {ended, &Zipper.insert_right(&1, 0)},
      insert_child_of_end: {ended, &Zipper.insert_child(&1, 0)},
      path_of_end: {ended, &Zipper.path/1},
      rightmost_from_end: {ended, &Zipper.rightmost/1},
      leftmost_from_end: {ended, &Zipper.leftmost/1},
      remove_end: {ended, &Zipper.remove/1},
      replace_end: {ended, &Zipper.replace(&1, 0)},
      edit_end: {ended, &Zipper.edit(&1, fn x -> x end)},
      map_end: {ended, &Zipper.map(&1, fn x -> x end)}
    ]
  end

  @tag obligation: "ex_zipper.error.I1"
  test "every failure raises ExZipper.Error with its reason and the focus at failure" do
    for {reason, {zipper, operation}} <- failures() do
      error = assert_zipper_error(reason, fn -> operation.(zipper) end)
      assert error.focus == Zipper.node(zipper), "wrong focus for #{inspect(reason)}"
    end
  end

  @tag obligation: "ex_zipper.error.I1"
  test "a pipeline raises at the step that failed, not at a later step" do
    zipper = Zipper.list_zipper(@tree)

    error =
      assert_raise ExZipper.Error, fn ->
        zipper |> Zipper.down() |> Zipper.left() |> Zipper.edit(&(&1 * 10))
      end

    assert error.reason == :left_from_leftmost
    assert error.focus == 1
  end

  @tag obligation: "ex_zipper.error.I2"
  test "the reasons are exactly the documented, public set" do
    assert failures() |> Keyword.keys() |> Enum.sort() == Enum.sort(@reasons)

    for reason <- @reasons do
      refute ExZipper.Error.message(%ExZipper.Error{reason: reason}) =~ "ExZipper error:",
             "#{inspect(reason)} has no message of its own"
    end
  end

  @tag obligation: "ex_zipper.error.I3"
  test "every reason has a distinct, non-empty message" do
    messages = for reason <- @reasons, do: Exception.message(%ExZipper.Error{reason: reason})

    assert Enum.all?(messages, &(is_binary(&1) and &1 != ""))
    assert length(Enum.uniq(messages)) == length(@reasons)
  end

  @tag obligation: "ex_zipper.error.I3"
  test "an unknown reason falls back to a generic message naming it" do
    assert Exception.message(%ExZipper.Error{reason: :something_else}) ==
             "ExZipper error: :something_else"
  end
end
