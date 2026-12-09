defmodule VotaSanremoWeb.MyInvitesLiveTest do
  use VotaSanremoWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import VotaSanremo.JuriesFixtures
  alias VotaSanremo.Juries

  defp create_invites(%{user: user}) do
    pending = jury_invite_fixture(%{user_id: user.id, status: :pending})
    accepted = jury_invite_fixture(%{user_id: user.id, status: :accepted})
    declined = jury_invite_fixture(%{user_id: user.id, status: :declined})
    %{invites: {pending, accepted, declined}}
  end

  describe "My Invites" do
    setup [:register_and_log_in_user, :create_invites]

    test "users can see their pending invites", %{conn: conn, invites: {pending, _, _}} do
      {:ok, live, html} = live(conn, ~p"/juries/my_invites")

      assert html =~ "My invites"
      jury_name = Juries.get_jury!(pending.jury_id).name
      assert html =~ jury_name
      assert has_element?(live, "#invites a[aria-label='Accept invitation to #{jury_name}']")
      assert has_element?(live, "#invites a[aria-label='Decline invitation to #{jury_name}']")
      assert has_element?(live, "#invites a.btn-primary", "Accept")
      assert has_element?(live, "#invites a.btn-ghost", "Decline")
    end

    test "users cannot see invites that are not pending", %{
      conn: conn,
      invites: {pending, accepted, declined}
    } do
      # Delete the pending invite for this test only
      Juries.delete_jury_invite(pending)

      {:ok, _live, html} = live(conn, ~p"/juries/my_invites")

      assert html =~ "You have no pending invites"
      jury_name = Juries.get_jury!(accepted.jury_id).name
      refute html =~ jury_name
      jury_name = Juries.get_jury!(declined.jury_id).name
      refute html =~ jury_name
    end

    test "users can navigate back to their juries", %{conn: conn} do
      {:ok, live, _html} = live(conn, ~p"/juries/my_invites")

      live
      |> element("a[href='/juries/personal']", "My Juries")
      |> render_click()

      assert_redirect(live, ~p"/juries/personal")
    end

    test "users can accept pending invites", %{
      conn: conn,
      invites: {pending, _, _}
    } do
      {:ok, live, html} = live(conn, ~p"/juries/my_invites")
      assert html =~ "Accept"
      assert html =~ "Decline"

      html =
        live
        |> element("#invites a", "Accept")
        |> render_click()

      jury_name = Juries.get_jury!(pending.jury_id).name
      assert html =~ "Invite accepted! You are now part of #{jury_name}"
      refute has_element?(live, "#invites", jury_name)
    end

    test "users can decline pending invites", %{
      conn: conn,
      invites: {pending, _, _}
    } do
      {:ok, live, _html} = live(conn, ~p"/juries/my_invites")

      html =
        live
        |> element("#invites a", "Decline")
        |> render_click()

      assert html =~ "Invite declined."
      jury_name = Juries.get_jury!(pending.jury_id).name
      refute has_element?(live, "#invites", jury_name)
    end

    test "an old link cannot accept a newer invitation", %{
      conn: conn,
      user: user,
      invites: {_, _, old}
    } do
      jury = Juries.get_jury!(old.jury_id)
      founder = VotaSanremo.Accounts.get_user!(jury.founder)
      assert {:ok, new} = Juries.invite_member(jury, founder, user)

      for path <- [
            ~p"/juries/my_invites/accept/#{old.id}",
            ~p"/juries/my_invites/decline/#{old.id}"
          ] do
        {:ok, live, _} = live(conn, path)
        assert render(live) =~ "This invitation is no longer valid."
        assert Juries.get_jury_invite!(new.id).status == :pending
        refute Juries.member?(jury, user)
      end
    end

    test "malformed invitation links show an invalid invitation message", %{conn: conn} do
      {:ok, live, _} = live(conn, ~p"/juries/my_invites/decline/not-a-number")
      assert render(live) =~ "This invitation is no longer valid."
    end
  end
end
