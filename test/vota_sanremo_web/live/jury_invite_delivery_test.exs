defmodule VotaSanremoWeb.JuryInviteDeliveryTest do
  use VotaSanremoWeb.ConnCase, async: false
  import Phoenix.LiveViewTest
  import VotaSanremo.{AccountsFixtures, JuriesFixtures}
  alias VotaSanremo.Juries

  setup [:register_and_log_in_user]

  test "a delivery failure reports the pending invitation rather than success", %{
    conn: conn,
    user: founder
  } do
    original_config = Application.get_env(:vota_sanremo, VotaSanremo.Mailer)

    Application.put_env(:vota_sanremo, VotaSanremo.Mailer,
      adapter: VotaSanremo.SwooshFailingAdapter
    )

    on_exit(fn -> Application.put_env(:vota_sanremo, VotaSanremo.Mailer, original_config) end)

    jury = jury_fixture(%{founder: founder.id})
    recipient = user_fixture()
    {:ok, live, _} = live(conn, ~p"/juries/#{jury.id}/members")

    live
    |> form("#search-jury-users-form", username: %{username: recipient.username})
    |> render_change()

    html = live |> element("#user-#{recipient.id} button", "Invite") |> render_click()

    assert html =~
             "The invitation was created, but the email could not be sent. Ask the user to check My invites."

    assert has_element?(live, "#pending-invites", recipient.username)
    assert Juries.get_jury_invite_by_jury_and_user(jury, recipient).status == :pending
  end
end
