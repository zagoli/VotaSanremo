defmodule VotaSanremoWeb.CoreComponentsTest do
  use VotaSanremoWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
  alias VotaSanremoWeb.CoreComponents

  test "labels identify text, select and textarea controls without an explicit id" do
    for {type, tag} <- [{"text", "input"}, {"select", "select"}, {"textarea", "textarea"}] do
      html =
        render_component(&CoreComponents.input/1, %{
          type: type,
          name: "example",
          label: "Example",
          value: "",
          options: []
        })

      document = LazyHTML.from_fragment(html)
      assert document |> LazyHTML.query("label[for='example']") |> LazyHTML.text() == "Example"
      assert document |> LazyHTML.query("#{tag}#example") |> LazyHTML.to_tree() != []
    end
  end
end
