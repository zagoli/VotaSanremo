defmodule VotaSanremoWeb.JuryMembersLive do
  use VotaSanremoWeb, :live_view
  import VotaSanremoWeb.SimpleList
  alias VotaSanremo.{Accounts, Juries, UserSearch}

  @impl true
  def mount(%{"jury_id" => jury_id}, _session, socket) do
    jury = Juries.get_jury_with_members(jury_id)
    user = socket.assigns.current_user
    is_founder = not is_nil(user) and user.id == jury.founder

    {:ok,
     socket
     |> assign(:jury, jury)
     |> assign(:founder, Accounts.get_user!(jury.founder))
     |> assign(:is_founder, is_founder)
     |> assign(:search_form, to_form(UserSearch.change_username()))
     |> assign(:search_results, [])
     |> assign(:searched, false)
     |> assign_pending_invites()}
  end

  defp assign_pending_invites(%{assigns: %{is_founder: true, jury: jury}} = socket) do
    assign(socket, :pending_invites, Juries.list_jury_pending_invites(jury))
  end

  defp assign_pending_invites(socket), do: assign(socket, :pending_invites, [])

  @impl true
  def handle_event("search", %{"username" => params}, %{assigns: %{is_founder: true}} = socket) do
    changeset = UserSearch.change_username(params)
    term = Map.get(params, "username", "")

    results =
      if changeset.valid? do
        Accounts.list_users_by_username(changeset)
        |> Enum.reject(&(&1.id == socket.assigns.current_user.id))
      else
        []
      end

    {:noreply,
     socket
     |> assign(:search_form, to_form(Map.put(changeset, :action, :validate)))
     |> assign(:search_results, results)
     |> assign(:searched, changeset.valid? and term != "")}
  end

  @impl true
  def handle_event("invite", %{"user_id" => user_id}, %{assigns: %{is_founder: true}} = socket) do
    user = Enum.find(socket.assigns.search_results, &(to_string(&1.id) == user_id))

    socket =
      if user do
        invite_member(socket, user)
      else
        put_flash(socket, :error, dgettext("juries", "User not found. Search again."))
      end

    {:noreply,
     socket
     |> assign(:jury, Juries.get_jury_with_members(socket.assigns.jury.id))
     |> assign_pending_invites()}
  end

  @impl true
  def handle_event("remove-member", %{"value" => member_id}, socket) do
    %{jury: jury, current_user: current_user} = socket.assigns
    member = Enum.find(jury.members, &(to_string(&1.id) == member_id))

    if current_user && current_user.id == jury.founder && member do
      case Juries.member_exit(jury, member) do
        :ok ->
          {:noreply,
           socket
           |> assign(:jury, Juries.get_jury_with_members(jury.id))
           |> assign_pending_invites()
           |> put_flash(:info, dgettext("juries", "Member removed!"))}

        :error ->
          {:noreply, put_flash(socket, :error, dgettext("juries", "Error removing member."))}
      end
    else
      {:noreply, put_flash(socket, :error, dgettext("juries", "You cannot remove this member."))}
    end
  end

  def handle_event(_event, _params, socket) do
    {:noreply, put_flash(socket, :error, dgettext("juries", "You are not allowed to do this."))}
  end

  defp invite_member(socket, user) do
    %{jury: jury, current_user: founder} = socket.assigns

    case Juries.invite_member(jury, founder, user) do
      {:ok, invite} ->
        case Juries.deliver_user_invite(user, %{
               jury_name: jury.name,
               accept_url: url(~p"/juries/my_invites/accept/#{invite.id}"),
               decline_url: url(~p"/juries/my_invites/decline/#{invite.id}"),
               my_invites_url: url(~p"/juries/my_invites")
             }) do
          {:ok, _} ->
            put_flash(socket, :info, dgettext("juries", "User invited"))

          {:error, _} ->
            put_flash(
              socket,
              :error,
              dgettext(
                "juries",
                "The invitation was created, but the email could not be sent. Ask the user to check My invites."
              )
            )
        end

      {:error, :already_member} ->
        put_flash(socket, :error, dgettext("juries", "This user is already a member."))

      {:error, :already_invited} ->
        put_flash(socket, :error, dgettext("juries", "This user already has an invitation."))

      {:error, :self_invite} ->
        put_flash(socket, :error, dgettext("juries", "You cannot invite yourself!"))

      {:error, :user_not_found} ->
        put_flash(socket, :error, dgettext("juries", "User not found. Search again."))

      {:error, :not_authorized} ->
        put_flash(socket, :error, dgettext("juries", "You are not allowed to invite a user!"))

      {:error, _} ->
        put_flash(socket, :error, dgettext("juries", "Error inviting user"))
    end
  end

  defp result_status(user, jury, pending_invites) do
    cond do
      Enum.any?(jury.members, &(&1.id == user.id)) -> :member
      Enum.any?(pending_invites, &(&1.user_id == user.id)) -> :pending
      true -> :available
    end
  end
end
