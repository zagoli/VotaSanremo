defmodule VotaSanremoWeb.MyInvitesLive do
  use VotaSanremoWeb, :live_view
  alias VotaSanremo.Juries

  @impl true
  def mount(_params, _session, socket) do
    {:ok, socket |> assign_pending_invites()}
  end

  defp assign_pending_invites(%{assigns: %{current_user: user}} = socket) do
    assign(socket, :pending_invites, Juries.list_user_pending_invites(user))
  end

  @impl true
  def handle_params(params, _uri, socket) do
    if connected?(socket) do
      {:noreply, apply_action(socket, socket.assigns.live_action, params)}
    else
      {:noreply, socket}
    end
  end

  defp apply_action(socket, :index, _), do: socket

  defp apply_action(socket, :accept, %{"jury_invite_id" => jury_invite_id}) do
    jury_invite = invite_from_string_id(socket.assigns.pending_invites, jury_invite_id)

    case Juries.accept_invite(jury_invite) do
      {:ok, _} ->
        socket
        |> put_flash(
          :info,
          dgettext("juries", "Invite accepted! You are now part of %{jury_name}",
            jury_name: jury_invite.jury.name
          )
        )
        |> assign_pending_invites()

      {:error, :not_pending} ->
        socket
        |> put_flash(:error, dgettext("juries", "This invitation is no longer valid."))
        |> assign_pending_invites()

      {:error, _} ->
        socket
        |> put_flash(:error, dgettext("juries", "Error while accepting this invite. Sorry!"))

      nil ->
        socket
        |> put_flash(:error, dgettext("juries", "This invitation is no longer valid."))
    end
  end

  defp apply_action(socket, :decline, %{"jury_invite_id" => jury_invite_id}) do
    jury_invite = invite_from_string_id(socket.assigns.pending_invites, jury_invite_id)

    case Juries.decline_invite(jury_invite) do
      {:ok, _} ->
        socket
        |> put_flash(:info, dgettext("juries", "Invite declined."))
        |> assign_pending_invites()

      {:error, :not_pending} ->
        socket
        |> put_flash(:error, dgettext("juries", "This invitation is no longer valid."))
        |> assign_pending_invites()

      {:error, _} ->
        socket
        |> put_flash(:error, dgettext("juries", "Error while declining this invite. Sorry!"))

      nil ->
        socket
        |> put_flash(:error, dgettext("juries", "This invitation is no longer valid."))
    end
  end

  defp invite_from_string_id(invites, invite_id)
       when is_binary(invite_id) and is_list(invites) do
    case Integer.parse(invite_id) do
      {id, ""} -> Enum.find(invites, &(&1.id == id))
      _ -> nil
    end
  end
end
