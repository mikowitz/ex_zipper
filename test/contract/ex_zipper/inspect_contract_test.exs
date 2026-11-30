defmodule ExZipper.InspectContractTest do
  use Covenant.Case, component: "ex_zipper.inspect", async: true

  alias ExZipper.Zipper

  @tree [1, [], [2, 3, [4, 5]]]

  defp walk_to_end(zipper) do
    if Zipper.end?(zipper), do: zipper, else: walk_to_end(Zipper.next(zipper))
  end

  @tag obligation: "ex_zipper.inspect.I1"
  test "at the root, the focus is followed by an ellipsis" do
    assert inspect(Zipper.list_zipper(@tree)) == "#ExZipper.Zipper<[1, [], [2, 3, [4, 5]]] ...>"
  end

  @tag obligation: "ex_zipper.inspect.I1"
  test "below the root, including on the last node, the focus is between ellipses" do
    zipper = Zipper.list_zipper(@tree)

    assert inspect(Zipper.down(zipper)) == "#ExZipper.Zipper<... 1 ...>"
    assert inspect(Zipper.find(zipper, &(&1 == 5))) == "#ExZipper.Zipper<... 5 ...>"
  end

  @tag obligation: "ex_zipper.inspect.I1"
  test "at the end of a walk, an ellipsis is followed by the root" do
    ended = @tree |> Zipper.list_zipper() |> walk_to_end()

    assert inspect(ended) == "#ExZipper.Zipper<... [1, [], [2, 3, [4, 5]]]>"
    assert inspect(Zipper.root(ended)) == "#ExZipper.Zipper<[1, [], [2, 3, [4, 5]]] ...>"
  end

  @tag obligation: "ex_zipper.inspect.I1"
  test "the focus is rendered with its own Inspect implementation" do
    zipper = Zipper.zipper(&is_list/1, & &1, fn _, c -> c end, [~D[2026-01-02]])

    assert inspect(Zipper.down(zipper)) == "#ExZipper.Zipper<... ~D[2026-01-02] ...>"
  end

  @tag obligation: "ex_zipper.inspect.I2"
  test "the stored functions and crumbs are never shown" do
    rendered = @tree |> Zipper.list_zipper() |> Zipper.down() |> inspect()

    refute rendered =~ "functions"
    refute rendered =~ "crumbs"
    refute rendered =~ "#Function"
  end

  @tag obligation: "ex_zipper.inspect.I2"
  test "inspect options apply to the focus" do
    zipper = Zipper.list_zipper(Enum.to_list(1..100))
    assert inspect(zipper, limit: 3) == "#ExZipper.Zipper<[1, 2, 3, ...] ...>"

    charlist = Zipper.list_zipper([~c"hi"]) |> Zipper.down()
    assert inspect(charlist, charlists: :as_lists) == "#ExZipper.Zipper<... [104, 105] ...>"
    assert inspect(charlist, charlists: :as_charlists) == "#ExZipper.Zipper<... ~c\"hi\" ...>"
  end
end
