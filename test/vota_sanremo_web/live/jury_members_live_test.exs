defmodule VotaSanremoWeb.JuryMembersLiveTest do
  use VotaSanremoWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import VotaSanremo.JuriesFixtures
  import VotaSanremo.AccountsFixtures
  import VotaSanremo.JuriesFixtures

  defp create_juries(%{user: user}) do
    %{jury: jury_fixture(%{founder: user.id}), other_jury: jury_fixture()}
  end

  defp create_other_user(_) do
    %{other_user: user_fixture()}
  end

  defp create_invite(%{jury: jury, other_user: other_user}) do
    %{
      invite: jury_invite_fixture(%{jury_id: jury.id, user_id: other_user.id, status: :pending})
    }
  end

  describe "Guest user" do
    setup _ do
      %{jury: jury_fixture()}
    end

    test "The page loads successfully", %{conn: conn, jury: jury} do
      assert {:ok, _live, _html} = live(conn, ~p"/juries/#{jury.id}/members")
    end
  end

  describe "View founder and members" do
    alias VotaSanremo.Juries

    setup [:register_and_log_in_user, :create_juries]

    setup %{other_jury: jury} do
      first_user = user_fixture()
      second_user = user_fixture()

      Juries.add_member(jury, first_user)
      Juries.add_member(jury, second_user)

      %{members: [first_user, second_user]}
    end

    test "It is possible to view jury members", %{conn: conn, other_jury: jury, members: members} do
      {:ok, live, _html} = live(conn, ~p"/juries/#{jury.id}/members")

      Enum.each(members, fn member ->
        assert has_element?(live, "#members", member.username)
      end)
    end

    test "When clicking on a member, the user is redirected to that member's profile", %{
      conn: conn,
      other_jury: jury,
      members: [member | _]
    } do
      {:ok, live, _html} = live(conn, ~p"/juries/#{jury.id}/members")

      live
      |> element("#members li a", member.username)
      |> render_click()

      assert_redirect(live, ~p"/users/profile/#{member.id}")
    end
  end

  describe "Invite member" do
    setup [:register_and_log_in_user, :create_juries, :create_other_user]

    test "user search has an associated label", %{conn: conn, jury: jury} do
      {:ok, live, _html} = live(conn, ~p"/juries/#{jury.id}/members")

      assert has_element?(
               live,
               "#search-jury-users-form label[for='username_username']",
               "Username"
             )

      assert has_element?(live, "#search-jury-users-form input#username_username")
    end

    test "It is possible to invite a member to a jury when founder", %{
      conn: conn,
      jury: jury,
      other_user: other_user
    } do
      {:ok, live, _html} = live(conn, ~p"/juries/#{jury.id}/members")

      live
      |> form("#search-jury-users-form", username: %{username: other_user.username})
      |> render_change()

      assert has_element?(
               live,
               "#user-#{other_user.id} button[aria-label='Invite #{other_user.username}']"
             )

      html = live |> element("#user-#{other_user.id} button", "Invite") |> render_click()
      assert html =~ "User invited"
      assert has_element?(live, "#pending-invites", other_user.username)
      assert has_element?(live, "#user-#{other_user.id}", "Invitation pending")
    end

    test "A founder cannot invite himself", %{conn: conn, user: user, jury: jury} do
      {:ok, live, _html} = live(conn, ~p"/juries/#{jury.id}/members")

      live
      |> form("#search-jury-users-form", username: %{username: user.username})
      |> render_change()

      refute live
             |> has_element?("#user-#{user.id}")
    end

    test "When not a founder, the button to invite a user is not present", %{
      conn: conn,
      other_jury: jury
    } do
      {:ok, live, _html} = live(conn, ~p"/juries/#{jury.id}/members")
      refute has_element?(live, "#search-jury-users-form")
    end

    test "search shows member and pending states, and explains empty results", %{
      conn: conn,
      jury: jury,
      other_user: other_user
    } do
      VotaSanremo.Juries.add_member(jury, other_user)
      {:ok, live, _} = live(conn, ~p"/juries/#{jury.id}/members")

      live
      |> form("#search-jury-users-form", username: %{username: other_user.username})
      |> render_change()

      assert has_element?(live, "#user-#{other_user.id}", "Already a member")
      refute has_element?(live, "#user-#{other_user.id} button", "Invite")

      html =
        live
        |> form("#search-jury-users-form", username: %{username: "noresults123"})
        |> render_change()

      assert html =~ "No users found. Try another username."
    end

    test "a declined user can be invited again from search", %{
      conn: conn,
      jury: jury,
      other_user: other_user
    } do
      old =
        jury_invite_fixture(%{jury_id: jury.id, user_id: other_user.id, status: :declined})

      {:ok, live, _} = live(conn, ~p"/juries/#{jury.id}/members")

      live
      |> form("#search-jury-users-form", username: %{username: other_user.username})
      |> render_change()

      assert live |> element("#user-#{other_user.id} button", "Invite") |> render_click() =~
               "User invited"

      new = VotaSanremo.Juries.get_jury_invite_by_jury_and_user(jury, other_user)
      assert new.id != old.id
      assert new.status == :pending
    end

    test "an accepted invitation without membership can be replaced", %{
      conn: conn,
      jury: jury,
      other_user: other_user
    } do
      old = jury_invite_fixture(%{jury_id: jury.id, user_id: other_user.id, status: :accepted})
      {:ok, live, _} = live(conn, ~p"/juries/#{jury.id}/members")

      live
      |> form("#search-jury-users-form", username: %{username: other_user.username})
      |> render_change()

      assert live |> element("#user-#{other_user.id} button", "Invite") |> render_click() =~
               "User invited"

      new = VotaSanremo.Juries.get_jury_invite_by_jury_and_user(jury, other_user)
      assert new.id != old.id
      assert new.status == :pending
      assert has_element?(live, "#user-#{other_user.id}", "Invitation pending")
    end

    test "a non-founder cannot forge an invitation or member removal event", %{
      conn: conn,
      other_jury: jury,
      other_user: other_user
    } do
      VotaSanremo.Juries.add_member(jury, other_user)
      {:ok, live, _} = live(conn, ~p"/juries/#{jury.id}/members")
      render_hook(live, "invite", %{"user_id" => to_string(other_user.id)})
      render_hook(live, "remove-member", %{"value" => to_string(other_user.id)})
      assert VotaSanremo.Juries.member?(jury, other_user)
      assert VotaSanremo.Juries.get_jury_invite_by_jury_and_user(jury, other_user) == nil
    end
  end

  describe "View sent invites" do
    setup [:register_and_log_in_user, :create_juries, :create_other_user, :create_invite]

    test "It is possible to view sent invites when founder", %{
      conn: conn,
      jury: jury,
      other_user: other_user
    } do
      {:ok, live, _html} = live(conn, ~p"/juries/#{jury.id}/members")
      assert has_element?(live, "h2", "Pending sent invites")
      assert has_element?(live, "#pending-invites", other_user.username)
    end

    test "When not a founder, the pending invites section is not present", %{
      conn: conn,
      other_jury: jury
    } do
      {:ok, _live, html} = live(conn, ~p"/juries/#{jury.id}/members")

      refute html =~ "Pending invites"
    end
  end

  describe "Remove a member from a jury" do
    alias VotaSanremo.Juries
    setup [:register_and_log_in_user, :create_juries, :create_other_user, :create_invite]

    test "It is possible to remove a member from a jury when founder", %{
      conn: conn,
      jury: founded_jury,
      other_user: member
    } do
      Juries.add_member(founded_jury, member)

      {:ok, live, _html} = live(conn, ~p"/juries/#{founded_jury.id}/members")

      assert has_element?(live, "#members button[data-confirm]", "Remove")
      assert has_element?(live, "#members button[aria-label='Remove #{member.username}']")

      html =
        live
        |> element("#members li button", "Remove")
        |> render_click()

      assert html =~ "Member removed!"

      refute has_element?(live, "#members", member.username)
    end

    test "It is not possible to remove a member from a jury when not founder", %{
      conn: conn,
      other_jury: jury
    } do
      member = user_fixture()
      Juries.add_member(jury, member)

      {:ok, live, _html} = live(conn, ~p"/juries/#{jury.id}/members")

      refute has_element?(live, "#members li button", "Remove")
    end
  end
end
