defmodule VotaSanremoWeb.CoreComponents do
  @moduledoc """
  Provides core UI components built on DaisyUI v5 and Tailwind CSS v4.

  At first glance, this module may seem daunting, but its goal is to provide
  core building blocks for your application, such as modals, tables, and
  forms. The components consist mostly of markup and are well-documented
  with doc strings and declarative assigns. You may customize and style
  them in any way you want, based on your application growth and needs.

  Components use DaisyUI v5 for theming and Tailwind CSS v4 for utilities.
  Icons are provided by [heroicons](https://heroicons.com). See `icon/1` for usage.
  """
  use Phoenix.Component

  alias Phoenix.LiveView.JS
  use Gettext, backend: VotaSanremoWeb.Gettext

  @doc """
  Renders a navigation link for the sidebar that goes to the given path.
  Intended to be used inside a DaisyUI `<ul class="menu">` list.
  """
  attr :path, :any, required: true, doc: "the path to navigate to"
  attr :method, :string, default: "get", doc: "the optional method used to navigate"
  attr :icon, :string, default: nil, doc: "optional heroicon name (e.g. hero-home)"

  slot :inner_block, required: true, doc: "the text to display"

  def sidenav_link(assigns) do
    ~H"""
    <li>
      <.link href={@path} method={@method}>
        <.icon :if={@icon} name={@icon} class="size-4" />
        {render_slot(@inner_block)}
      </.link>
    </li>
    """
  end

  @doc """
  Renders a DaisyUI modal dialog.

  ## Examples

      <.modal id="confirm-modal">
        This is a modal.
      </.modal>

  JS commands may be passed to the `:on_cancel` to configure
  the closing/cancel event, for example:

      <.modal id="confirm" on_cancel={JS.navigate(~p"/posts")}>
        This is another modal.
      </.modal>

  """
  attr :id, :string, required: true
  attr :show, :boolean, default: false
  attr :on_cancel, JS, default: %JS{}
  slot :inner_block, required: true

  def modal(assigns) do
    ~H"""
    <div
      id={@id}
      phx-mounted={@show && show_modal(@id)}
      phx-remove={hide_modal(@id)}
      data-cancel={JS.exec(@on_cancel, "phx-remove")}
      class="modal"
      role="dialog"
      aria-modal="true"
    >
      <.focus_wrap
        id={"#{@id}-container"}
        phx-window-keydown={JS.exec("data-cancel", to: "##{@id}")}
        phx-key="escape"
        class="modal-box relative w-full max-w-2xl shadow-xl"
      >
        <button
          phx-click={JS.exec("data-cancel", to: "##{@id}")}
          type="button"
          class="btn btn-ghost btn-circle btn-sm absolute right-3 top-3"
          aria-label={dgettext("default", "close")}
        >
          <.icon name="hero-x-mark-solid" class="size-5" />
        </button>

        <div id={"#{@id}-content"} class="mt-2">
          {render_slot(@inner_block)}
        </div>
      </.focus_wrap>

      <div
        class="modal-backdrop"
        phx-click={JS.exec("data-cancel", to: "##{@id}")}
      >
        <button type="button">{dgettext("default", "close")}</button>
      </div>
    </div>
    """
  end

  @doc """
  Renders flash notices using DaisyUI alert components.

  ## Examples

      <.flash kind={:info} flash={@flash} />
      <.flash kind={:info} phx-mounted={show("#flash")}>Welcome Back!</.flash>
  """
  attr :id, :string, doc: "the optional id of flash container"
  attr :flash, :map, default: %{}, doc: "the map of flash messages to display"
  attr :title, :string, default: nil
  attr :kind, :atom, values: [:info, :error], doc: "used for styling and flash lookup"
  attr :rest, :global, doc: "the arbitrary HTML attributes to add to the flash container"

  slot :inner_block, doc: "the optional inner block that renders the flash message"

  def flash(assigns) do
    assigns = assign_new(assigns, :id, fn -> "flash-#{assigns.kind}" end)

    ~H"""
    <div
      :if={msg = render_slot(@inner_block) || Phoenix.Flash.get(@flash, @kind)}
      id={@id}
      phx-click={JS.push("lv:clear-flash", value: %{key: @kind}) |> hide("##{@id}")}
      role="alert"
      class={[
        "alert shadow-lg cursor-pointer w-80 sm:w-96",
        @kind == :info && "alert-success",
        @kind == :error && "alert-error"
      ]}
      {@rest}
    >
      <.icon :if={@kind == :info} name="hero-information-circle-mini" class="size-5 shrink-0" />
      <.icon :if={@kind == :error} name="hero-exclamation-circle-mini" class="size-5 shrink-0" />

      <div class="flex flex-col gap-0.5 min-w-0">
        <span :if={@title} class="font-semibold text-sm">{@title}</span>
        <span class="text-sm">{msg}</span>
      </div>

      <button
        type="button"
        class="btn btn-ghost btn-circle btn-xs ml-auto"
        aria-label={dgettext("default", "close")}
      >
        <.icon name="hero-x-mark-solid" class="size-4" />
      </button>
    </div>
    """
  end

  @doc """
  Shows the flash group with standard titles and content.
  Uses DaisyUI `toast` positioning for stacked alerts.

  ## Examples

      <.flash_group flash={@flash} />
  """
  attr :flash, :map, required: true, doc: "the map of flash messages"
  attr :id, :string, default: "flash-group", doc: "the optional id of flash container"

  def flash_group(assigns) do
    ~H"""
    <div id={@id} class="toast toast-top toast-end z-50">
      <.flash kind={:info} title={dgettext("default", "Success!")} flash={@flash} />
      <.flash kind={:error} title={dgettext("default", "Error!")} flash={@flash} />
      <.flash
        id="client-error"
        kind={:error}
        title={dgettext("default", "We can't find the internet")}
        phx-disconnected={show(".phx-client-error #client-error")}
        phx-connected={hide("#client-error")}
        hidden
      >
        {dgettext("default", "Attempting to reconnect")}
        <.icon name="hero-arrow-path" class="ml-1 size-3 animate-spin" />
      </.flash>

      <.flash
        id="server-error"
        kind={:error}
        title={dgettext("default", "Something went wrong!")}
        phx-disconnected={show(".phx-server-error #server-error")}
        phx-connected={hide("#server-error")}
        hidden
      >
        {dgettext("default", "Hang in there while we get back on track")}
        <.icon name="hero-arrow-path" class="ml-1 size-3 animate-spin" />
      </.flash>
    </div>
    """
  end

  @doc """
  Renders a simple form.

  ## Examples

      <.simple_form for={@form} phx-change="validate" phx-submit="save">
        <.input field={@form[:email]} label="Email"/>
        <.input field={@form[:username]} label="Username" />
        <:actions>
          <.button>Save</.button>
        </:actions>
      </.simple_form>
  """
  attr :for, :any, required: true, doc: "the datastructure for the form"
  attr :as, :any, default: nil, doc: "the server side parameter to collect all input under"

  attr :rest, :global,
    include: ~w(autocomplete name rel action enctype method novalidate target multipart),
    doc: "the arbitrary HTML attributes to apply to the form tag"

  slot :inner_block, required: true
  slot :actions, doc: "the slot for form actions, such as a submit button"

  def simple_form(assigns) do
    ~H"""
    <.form :let={f} for={@for} as={@as} {@rest}>
      <div class="space-y-4">
        {render_slot(@inner_block, f)}
        <div
          :for={action <- @actions}
          class="mt-4 flex flex-row-reverse items-center justify-between gap-6"
        >
          {render_slot(action, f)}
        </div>
      </div>
    </.form>
    """
  end

  @doc """
  Renders a DaisyUI button.

  ## Examples

      <.button>Send!</.button>
      <.button phx-click="go" class="ml-2">Send!</.button>
      <.button variant="outline">Cancel</.button>
  """
  attr :type, :string, default: nil
  attr :class, :string, default: nil

  attr :variant, :string,
    default: "primary",
    values: ~w(primary secondary accent neutral ghost outline error warning success info)

  attr :size, :string, default: nil, values: [nil, "xs", "sm", "md", "lg", "xl"]
  attr :rest, :global, include: ~w(disabled form name value)

  slot :inner_block, required: true

  def button(assigns) do
    ~H"""
    <button
      type={@type}
      class={[
        "btn",
        variant_class(@variant),
        size_class(@size),
        "phx-submit-loading:opacity-75",
        @class
      ]}
      {@rest}
    >
      {render_slot(@inner_block)}
    </button>
    """
  end

  @doc """
  Renders a navigation link styled as a DaisyUI button.
  """
  attr :path, :any, required: true, doc: "the path to navigate to"
  attr :class, :string, default: nil

  attr :variant, :string,
    default: "primary",
    values: ~w(primary secondary accent neutral ghost outline error warning success info)

  attr :size, :string, default: nil, values: [nil, "xs", "sm", "md", "lg", "xl"]
  attr :rest, :global

  slot :inner_block, required: true, doc: "the text to display"

  def button_link(assigns) do
    ~H"""
    <.link
      patch={@path}
      class={[
        "btn",
        variant_class(@variant),
        size_class(@size),
        "phx-submit-loading:opacity-75",
        @class
      ]}
      {@rest}
    >
      {render_slot(@inner_block)}
    </.link>
    """
  end

  defp variant_class("primary"), do: "btn-primary"
  defp variant_class("secondary"), do: "btn-secondary"
  defp variant_class("accent"), do: "btn-accent"
  defp variant_class("neutral"), do: "btn-neutral"
  defp variant_class("ghost"), do: "btn-ghost"
  defp variant_class("outline"), do: "btn-outline"
  defp variant_class("error"), do: "btn-error"
  defp variant_class("warning"), do: "btn-warning"
  defp variant_class("success"), do: "btn-success"
  defp variant_class("info"), do: "btn-info"
  defp variant_class(_), do: "btn-primary"

  defp size_class(nil), do: nil
  defp size_class("xs"), do: "btn-xs"
  defp size_class("sm"), do: "btn-sm"
  defp size_class("md"), do: "btn-md"
  defp size_class("lg"), do: "btn-lg"
  defp size_class("xl"), do: "btn-xl"

  @doc """
  Renders an input with label and error messages.

  A `Phoenix.HTML.FormField` may be passed as argument,
  which is used to retrieve the input name, id, and values.
  Otherwise all attributes may be passed explicitly.

  ## Types

  This function accepts all HTML input types, considering that:

    * You may also set `type="select"` to render a `<select>` tag

    * `type="checkbox"` is used exclusively to render boolean values

    * For live file uploads, see `Phoenix.Component.live_file_input/1`

  See https://developer.mozilla.org/en-US/docs/Web/HTML/Element/input
  for more information.

  ## Examples

      <.input field={@form[:email]} type="email" />
      <.input name="my-input" errors={["oh no!"]} />
  """
  attr :id, :any, default: nil
  attr :name, :any
  attr :label, :string, default: nil
  attr :value, :any
  attr :class, :string, default: nil
  attr :container_class, :string, default: nil

  attr :type, :string,
    default: "text",
    values: ~w(checkbox color date datetime-local email file hidden month number password
               range radio search select tel text textarea time url week)

  attr :field, Phoenix.HTML.FormField,
    doc: "a form field struct retrieved from the form, for example: @form[:email]"

  attr :errors, :list, default: []
  attr :checked, :boolean, doc: "the checked flag for checkbox inputs"
  attr :prompt, :string, default: nil, doc: "the prompt for select inputs"
  attr :options, :list, doc: "the options to pass to Phoenix.HTML.Form.options_for_select/2"
  attr :multiple, :boolean, default: false, doc: "the multiple flag for select inputs"

  attr :rest, :global,
    include: ~w(accept autocomplete capture cols disabled form list max maxlength min minlength
                multiple pattern placeholder readonly required rows size step)

  slot :inner_block

  def input(%{field: %Phoenix.HTML.FormField{} = field} = assigns) do
    errors = if Phoenix.Component.used_input?(field), do: field.errors, else: []

    assigns
    |> assign(field: nil, id: assigns.id || field.id)
    |> assign(:errors, Enum.map(errors, &translate_error(&1)))
    |> assign_new(:name, fn -> if assigns.multiple, do: field.name <> "[]", else: field.name end)
    |> assign_new(:value, fn -> field.value end)
    |> input()
  end

  def input(%{type: "checkbox"} = assigns) do
    assigns =
      assign_new(assigns, :checked, fn ->
        Phoenix.HTML.Form.normalize_value("checkbox", assigns[:value])
      end)

    ~H"""
    <fieldset class={["fieldset", @container_class]}>
      <label class="label cursor-pointer justify-start gap-3">
        <input type="hidden" name={@name} value="false" />
        <input
          type="checkbox"
          id={@id}
          name={@name}
          value="true"
          checked={@checked}
          class={["checkbox", @errors != [] && "checkbox-error", @class]}
          {@rest}
        />
        <span class="label-text">{@label}</span>
      </label>
      <.error :for={msg <- @errors}>{msg}</.error>
    </fieldset>
    """
  end

  def input(%{type: "select"} = assigns) do
    ~H"""
    <fieldset class={["fieldset", @container_class]}>
      <label :if={@label} for={@id || @name} class="fieldset-legend">{@label}</label>
      <select
        id={@id || (@label && @name)}
        name={@name}
        class={["select w-full", @errors != [] && "select-error", @class]}
        multiple={@multiple}
        {@rest}
      >
        <option :if={@prompt} value="">{@prompt}</option>
        {Phoenix.HTML.Form.options_for_select(@options, @value)}
      </select>
      <.error :for={msg <- @errors}>{msg}</.error>
    </fieldset>
    """
  end

  def input(%{type: "textarea"} = assigns) do
    ~H"""
    <fieldset class={["fieldset", @container_class]}>
      <label :if={@label} for={@id || @name} class="fieldset-legend">{@label}</label>
      <textarea
        id={@id || (@label && @name)}
        name={@name}
        class={[
          "textarea w-full min-h-24",
          @errors == [] && "textarea",
          @errors != [] && "textarea-error",
          @class
        ]}
        {@rest}
      ><%= Phoenix.HTML.Form.normalize_value("textarea", @value) %></textarea>
      <.error :for={msg <- @errors}>{msg}</.error>
    </fieldset>
    """
  end

  # All other inputs text, datetime-local, url, password, etc. are handled here...
  def input(assigns) do
    ~H"""
    <fieldset class={["fieldset", @container_class]}>
      <label :if={@label} for={@id || @name} class="fieldset-legend">{@label}</label>
      <input
        type={@type}
        name={@name}
        id={@id || (@label && @name)}
        value={Phoenix.HTML.Form.normalize_value(@type, @value)}
        class={
          @class ||
            [
              "input w-full",
              @errors != [] && "input-error"
            ]
        }
        {@rest}
      />
      <.error :for={msg <- @errors}>{msg}</.error>
    </fieldset>
    """
  end

  @doc """
  Provides a radio group input for a given form field using DaisyUI radio buttons.

  ## Examples

      <.radio_group field={@form[:tip]}>
        <:radio value="0">No Tip</:radio>
        <:radio value="10">10%</:radio>
        <:radio value="20">20%</:radio>
      </.radio_group>
  """
  attr :field, Phoenix.HTML.FormField, required: true
  attr :class, :string, default: ""
  attr :label, :string, default: nil

  slot :radio, required: true do
    attr :value, :any, required: true
  end

  slot :inner_block

  def radio_group(assigns) do
    ~H"""
    <fieldset class={["fieldset", @class]}>
      <legend :if={@label} class="fieldset-legend">{@label}</legend>
      {render_slot(@inner_block)}
      <div
        :for={{%{value: value} = rad, idx} <- Enum.with_index(@radio)}
        class="flex items-center gap-2"
      >
        <input
          type="radio"
          name={@field.name}
          id={"#{@field.id}-#{idx}"}
          value={value}
          checked={to_string(@field.value) == to_string(value)}
          class="radio radio-primary"
        />
        <label for={"#{@field.id}-#{idx}"} class="label-text cursor-pointer">
          {render_slot(rad)}
        </label>
      </div>
    </fieldset>
    """
  end

  @doc """
  Renders a label.
  """
  attr :for, :string, default: nil
  slot :inner_block, required: true

  def label(assigns) do
    ~H"""
    <label for={@for} class="label label-text font-semibold">
      {render_slot(@inner_block)}
    </label>
    """
  end

  @doc """
  Generates a generic error message.
  """
  slot :inner_block, required: true

  def error(assigns) do
    ~H"""
    <p class="fieldset-label text-error flex items-center gap-2 mt-1">
      <.icon name="hero-exclamation-circle-mini" class="size-4 shrink-0" />
      {render_slot(@inner_block)}
    </p>
    """
  end

  @doc """
  Renders a header with title.
  """
  attr :class, :string, default: nil

  slot :inner_block, required: true

  slot :subtitle do
    attr :class, :string
  end

  slot :actions

  def header(assigns) do
    ~H"""
    <header class={[@actions != [] && "flex items-center justify-between gap-6", @class]}>
      <div>
        <h1 class="text-xl font-bold leading-8 text-base-content">
          {render_slot(@inner_block)}
        </h1>

        <p
          :for={subtitle <- @subtitle}
          class={["mt-1 text-sm text-base-content/60", Map.get(subtitle, :class, "")]}
        >
          {render_slot(subtitle)}
        </p>
      </div>

      <div class="flex-none">{render_slot(@actions)}</div>
    </header>
    """
  end

  @doc ~S"""
  Renders a DaisyUI table with generic styling.

  ## Examples

      <.table id="users" rows={@users}>
        <:col :let={user} label="id"><%= user.id %></:col>
        <:col :let={user} label="username"><%= user.username %></:col>
      </.table>
  """
  attr :id, :string, required: true
  attr :rows, :list, required: true
  attr :row_id, :any, default: nil, doc: "the function for generating the row id"
  attr :row_click, :any, default: nil, doc: "the function for handling phx-click on each row"

  attr :row_item, :any,
    default: &Function.identity/1,
    doc: "the function for mapping each row before calling the :col and :action slots"

  slot :col, required: true do
    attr :label, :string
  end

  slot :action, doc: "the slot for showing user actions in the last table column"

  def table(assigns) do
    assigns =
      with %{rows: %Phoenix.LiveView.LiveStream{}} <- assigns do
        assign(assigns, row_id: assigns.row_id || fn {id, _item} -> id end)
      end

    ~H"""
    <div class="overflow-x-auto">
      <table class="table table-zebra w-full">
        <thead>
          <tr>
            <th :for={col <- @col} class="font-semibold">{col[:label]}</th>
            <th :if={@action != []}>
              <span class="sr-only">{dgettext("default", "Actions")}</span>
            </th>
          </tr>
        </thead>

        <tbody
          id={@id}
          phx-update={match?(%Phoenix.LiveView.LiveStream{}, @rows) && "stream"}
        >
          <tr
            :for={row <- @rows}
            id={@row_id && @row_id.(row)}
            class={[@row_click && "hover cursor-pointer"]}
          >
            <td
              :for={{col, i} <- Enum.with_index(@col)}
              phx-click={@row_click && @row_click.(row)}
            >
              <span class={[i == 0 && "font-semibold"]}>
                {render_slot(col, @row_item.(row))}
              </span>
            </td>

            <td :if={@action != []}>
              <div class="flex justify-end gap-2">
                <span
                  :for={action <- @action}
                  class="font-semibold"
                >
                  {render_slot(action, @row_item.(row))}
                </span>
              </div>
            </td>
          </tr>
        </tbody>
      </table>
    </div>
    """
  end

  @doc """
  Renders a data list.

  ## Examples

      <.list>
        <:item title="Title"><%= @post.title %></:item>
        <:item title="Views"><%= @post.views %></:item>
      </.list>
  """
  slot :item, required: true do
    attr :title, :string, required: true
  end

  def list(assigns) do
    ~H"""
    <div class="mt-8">
      <dl class="divide-y divide-base-200">
        <div :for={item <- @item} class="flex gap-4 py-4 text-sm sm:gap-8">
          <dt class="w-1/4 flex-none font-semibold opacity-70">{item.title}</dt>
          <dd>{render_slot(item)}</dd>
        </div>
      </dl>
    </div>
    """
  end

  @doc """
  Renders a back navigation link.

  ## Examples

      <.back navigate={~p"/posts"}>Back to posts</.back>
  """
  attr :navigate, :any, required: true
  attr :class, :string, default: nil
  slot :inner_block, required: true

  def back(assigns) do
    ~H"""
    <div class="mt-8">
      <.link
        navigate={@navigate}
        class={["link link-primary link-hover text-sm font-semibold flex items-center gap-1", @class]}
      >
        <.icon name="hero-arrow-left-solid" class="size-3" />
        {render_slot(@inner_block)}
      </.link>
    </div>
    """
  end

  @doc """
  Renders a [Heroicon](https://heroicons.com).

  Heroicons come in three styles – outline, solid, and mini.
  By default, the outline style is used, but solid and mini may
  be applied by using the `-solid` and `-mini` suffix.

  You can customize the size and colors of the icons by setting
  width, height, and background color classes.

  Icons are injected via the heroicons Tailwind v4 plugin configured in app.css.

  ## Examples

      <.icon name="hero-x-mark-solid" />
      <.icon name="hero-arrow-path" class="ml-1 size-3 animate-spin" />
  """
  attr :name, :string, required: true
  attr :class, :string, default: nil

  def icon(%{name: "hero-" <> _} = assigns) do
    ~H"""
    <span class={[@name, @class]} />
    """
  end

  ## JS Commands

  def show(js \\ %JS{}, selector) do
    JS.show(js,
      to: selector,
      transition:
        {"transition-all transform ease-out duration-300",
         "opacity-0 translate-y-4 sm:translate-y-0 sm:scale-95",
         "opacity-100 translate-y-0 sm:scale-100"}
    )
  end

  def hide(js \\ %JS{}, selector) do
    JS.hide(js,
      to: selector,
      time: 200,
      transition:
        {"transition-all transform ease-in duration-200",
         "opacity-100 translate-y-0 sm:scale-100",
         "opacity-0 translate-y-4 sm:translate-y-0 sm:scale-95"}
    )
  end

  @doc """
  Shows a DaisyUI modal by adding the `modal-open` class.
  """
  def show_modal(js \\ %JS{}, id) when is_binary(id) do
    js
    |> JS.add_class("modal-open", to: "##{id}")
    |> JS.add_class("overflow-hidden", to: "body")
    |> JS.focus_first(to: "##{id}-content")
  end

  @doc """
  Hides a DaisyUI modal by removing the `modal-open` class.
  """
  def hide_modal(js \\ %JS{}, id) do
    js
    |> JS.remove_class("modal-open", to: "##{id}")
    |> JS.remove_class("overflow-hidden", to: "body")
    |> JS.pop_focus()
  end

  @doc """
  Translates an error message using gettext.
  """
  def translate_error({msg, opts}) do
    # When using gettext, we typically pass the strings we want
    # to translate as a static argument:
    #
    #     # Translate the number of files with plural rules
    #     dngettext("errors", "1 file", "%{count} files", count)
    #
    # However the error messages in our forms and APIs are generated
    # dynamically, so we need to translate them by calling Gettext
    # with our gettext backend as first argument. Translations are
    # available in the errors.po file (as we use the "errors" domain).
    if count = opts[:count] do
      Gettext.dngettext(VotaSanremoWeb.Gettext, "errors", msg, msg, count, opts)
    else
      Gettext.dgettext(VotaSanremoWeb.Gettext, "errors", msg, opts)
    end
  end

  @doc """
  Translates the errors for a field from a keyword list of errors.
  """
  def translate_errors(errors, field) when is_list(errors) do
    for {^field, {msg, opts}} <- errors, do: translate_error({msg, opts})
  end

  @doc """
  Helper function to show a side drawer.
  """
  def show_drawer(selector, display \\ "block") do
    JS.show(%JS{},
      to: selector,
      display: display,
      transition: {"ease-in duration-200", "opacity-0", "opacity-100"},
      time: 150
    )
  end

  @doc """
  Helper function to hide a side drawer.
  """
  def hide_drawer(selector) do
    JS.hide(%JS{},
      to: selector,
      transition: {"ease-out duration-200", "opacity-100", "opacity-0"},
      time: 150
    )
  end
end
