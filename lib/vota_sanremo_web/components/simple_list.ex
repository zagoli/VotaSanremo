defmodule VotaSanremoWeb.SimpleList do
  use Phoenix.Component

  @doc """
  Renders a simple scrollable list.
  """
  attr :id, :string, default: ""
  attr :item_navigate, :any, default: nil, doc: "the function returning the path for each item"
  attr :class, :string, default: ""

  slot :item do
    attr :click_target, :any, doc: "the item that will be passed to `item_navigate` and actions"

    attr :item_id, :string,
      doc: "The optional id of the html element containing the item and actions"
  end

  slot :action, doc: "The actions for each item"

  def simple_list(assigns) do
    ~H"""
    <ul
      class={["list bg-base-100 rounded-box shadow-sm mt-4 border border-base-200", @class]}
      id={@id}
    >
      <li
        :for={item <- @item}
        class={[
          "list-row flex items-center",
          @item_navigate && "hover:bg-primary/5 transition-colors"
        ]}
        id={Map.get(item, :item_id)}
      >
        <.link
          :if={@item_navigate}
          class="flex min-h-11 min-w-0 flex-1 flex-col justify-center rounded [overflow-wrap:anywhere] focus-visible:outline focus-visible:outline-2 focus-visible:outline-primary"
          navigate={@item_navigate.(item.click_target)}
        >
          {render_slot(item)}
        </.link>
        <div :if={!@item_navigate} class="min-w-0 flex-1 [overflow-wrap:anywhere]">
          {render_slot(item)}
        </div>

        <div :if={@action != []}>{render_slot(@action, item.click_target)}</div>
      </li>
    </ul>
    """
  end
end
