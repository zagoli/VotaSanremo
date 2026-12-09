defmodule VotaSanremo.JuriesTest do
  use VotaSanremo.DataCase

  alias VotaSanremo.Juries

  describe "juries" do
    alias VotaSanremo.Juries.Jury
    import VotaSanremo.{JuriesFixtures, AccountsFixtures}

    @invalid_attrs %{name: nil, founder: -1}

    test "list_juries/0 returns all juries" do
      jury = jury_fixture()
      assert Juries.list_juries() == [jury]
    end

    test "list_top_juries/0 returns the ten juries with most members" do
      juries = for n <- 15..1//-1, do: %{jury: create_jury_with_n_members(n), member_count: n}

      top_juries = Juries.list_top_juries()
      assert Enum.count(top_juries) == 10

      assert top_juries == Enum.take(juries, 10)
    end

    test "list_top_juries/0 returns also juries without members" do
      jury = jury_fixture()
      top_juries = Juries.list_top_juries()
      assert top_juries == [%{jury: jury, member_count: 0}]
    end

    test "get_jury!/1 returns the jury with given id" do
      jury = jury_fixture()
      assert Juries.get_jury!(jury.id) == jury
    end

    test "get_jury/1 returns the jury with given id" do
      jury = jury_fixture()
      assert Juries.get_jury(jury.id) == jury
    end

    test "get_jury/1 returns nil if the id is not present" do
      assert Juries.get_jury(1) == nil
    end

    test "create_jury/1 with valid data creates a jury" do
      %{id: user_id} = user_fixture()
      valid_attrs = %{name: "someName", founder: user_id}

      assert {:ok, %Jury{} = jury} = Juries.create_jury(valid_attrs)
      assert jury.name == "someName"
      assert jury.founder == user_id
    end

    test "create_jury/1 with invalid data returns error changeset" do
      assert {:error, %Ecto.Changeset{}} = Juries.create_jury(@invalid_attrs)
    end

    test "update_jury/2 with valid data updates the jury" do
      jury = jury_fixture()
      update_attrs = %{name: "someUpdatedName"}

      assert {:ok, %Jury{} = jury} = Juries.update_jury(jury, update_attrs)
      assert jury.name == "someUpdatedName"
    end

    test "update_jury/2 with invalid data returns error changeset" do
      jury = jury_fixture()
      assert {:error, %Ecto.Changeset{}} = Juries.update_jury(jury, @invalid_attrs)
      assert jury == Juries.get_jury!(jury.id)
    end

    test "delete_jury/1 deletes the jury" do
      jury = jury_fixture()
      assert {:ok, %Jury{}} = Juries.delete_jury(jury)
      assert_raise Ecto.NoResultsError, fn -> Juries.get_jury!(jury.id) end
    end

    test "change_jury/1 returns a jury changeset" do
      jury = jury_fixture()
      assert %Ecto.Changeset{} = Juries.change_jury(jury)
    end

    test "get_jury_with_members/1 returns the jury with preloaded members" do
      jury = jury_fixture()
      user = user_fixture()
      assert {:ok, _} = Juries.add_member(jury, user)

      loaded_jury = Juries.get_jury_with_members(jury.id)
      assert loaded_jury.id == jury.id
      assert [member] = loaded_jury.members
      assert member.id == user.id
    end

    test "member_exit/2 removes the member and deletes the jury invite" do
      jury = jury_fixture()
      member = user_fixture()
      jury_invite_fixture(%{jury_id: jury.id, user_id: member.id})
      Juries.add_member(jury, member)

      assert Juries.member_exit(jury, member) == :ok

      refute Juries.member?(jury, member)

      assert Juries.get_jury_invite_by_jury_and_user(jury, member) == nil
    end

    test "member_exit/2 removes a member without an invite" do
      jury = jury_fixture()
      member = user_fixture()
      Juries.add_member(jury, member)

      assert Juries.member_exit(jury, member) == :ok
      refute Juries.member?(jury, member)
      assert Juries.member_exit(jury, member) == :error
    end

    test "member?/2 returns true if the user is a member of the jury" do
      jury = jury_fixture()
      member = user_fixture()
      Juries.add_member(jury, member)

      assert Juries.member?(jury, member)
    end

    test "member?/2 returns false if the user is not a member of the jury" do
      jury = jury_fixture()
      user = user_fixture()

      refute Juries.member?(jury, user)
    end

    defp create_jury_with_n_members(n) when is_integer(n) do
      jury = jury_fixture()

      Enum.each(1..n, fn _ ->
        user = user_fixture()
        Juries.add_member(jury, user)
      end)

      jury
    end
  end

  describe "jury_invites" do
    alias VotaSanremo.Juries.JuryInvite
    import VotaSanremo.{JuriesFixtures, AccountsFixtures}

    setup _ do
      %{user: user_fixture(), jury: jury_fixture()}
    end

    @invalid_attrs %{status: nil}

    test "list_jury_invites/0 returns all jury_invites" do
      jury_invite = jury_invite_fixture()
      assert Juries.list_jury_invites() == [jury_invite]
    end

    test "get_jury_invite!/1 returns the jury_invite with given id" do
      jury_invite = jury_invite_fixture()
      assert Juries.get_jury_invite!(jury_invite.id) == jury_invite
    end

    test "get_jury_invite_by_jury_and_user/2 returns the jury_invite with given user and jury" do
      jury = jury_fixture()
      user = user_fixture()
      jury_invite = jury_invite_fixture(%{jury_id: jury.id, user_id: user.id})
      assert Juries.get_jury_invite_by_jury_and_user(jury, user) == jury_invite
    end

    test "get_jury_invite_by_jury_and_user/2 returns nil when the invite is not present" do
      jury = jury_fixture()
      user = user_fixture()
      assert Juries.get_jury_invite_by_jury_and_user(jury, user) == nil
    end

    test "create_jury_invite/1 with valid data creates a jury_invite", %{
      user: user,
      jury: jury
    } do
      valid_attrs = %{status: :accepted, user_id: user.id, jury_id: jury.id}

      assert {:ok, %JuryInvite{} = jury_invite} =
               Juries.create_jury_invite(valid_attrs)

      assert jury_invite.status == :accepted
    end

    test "create_jury_invite/1 with invalid data returns error changeset" do
      assert {:error, %Ecto.Changeset{}} = Juries.create_jury_invite(@invalid_attrs)
    end

    test "update_jury_invite/2 with valid data updates the jury_invite" do
      jury_invite = jury_invite_fixture()
      update_attrs = %{status: :declined}

      assert {:ok, %JuryInvite{} = jury_invite} =
               Juries.update_jury_invite(jury_invite, update_attrs)

      assert jury_invite.status == :declined
    end

    test "update_jury_invite/2 with invalid data returns error changeset" do
      jury_invite = jury_invite_fixture()

      assert {:error, %Ecto.Changeset{}} =
               Juries.update_jury_invite(jury_invite, @invalid_attrs)

      assert jury_invite == Juries.get_jury_invite!(jury_invite.id)
    end

    test "delete_jury_invite/1 deletes the jury_invite" do
      jury_invite = jury_invite_fixture()
      assert {:ok, %JuryInvite{}} = Juries.delete_jury_invite(jury_invite)
      assert_raise Ecto.NoResultsError, fn -> Juries.get_jury_invite!(jury_invite.id) end
    end

    test "change_jury_invite/1 returns a jury_invite changeset" do
      jury_invite = jury_invite_fixture()
      assert %Ecto.Changeset{} = Juries.change_jury_invite(jury_invite)
    end

    test "validates unique contraints on user and jury", %{user: user, jury: jury} do
      jury_invite_fixture(%{user_id: user.id, jury_id: jury.id})

      assert {:error, changeset} =
               Juries.create_jury_invite(%{
                 user_id: user.id,
                 jury_id: jury.id,
                 status: :accepted
               })

      assert "has already been taken" in errors_on(changeset).jury_id
    end

    test "founder can reinvite a user after a decline without reactivating old links", %{
      user: user,
      jury: jury
    } do
      founder = VotaSanremo.Accounts.get_user!(jury.founder)
      old = jury_invite_fixture(%{user_id: user.id, jury_id: jury.id, status: :pending})
      assert {:ok, _} = Juries.decline_invite(old)
      assert {:ok, new} = Juries.invite_member(jury, founder, user)
      assert new.id != old.id
      assert new.status == :pending
      assert {:error, :not_pending} = Juries.accept_invite(old)
      assert Juries.get_jury_invite!(new.id).status == :pending
    end

    test "founder can replace an accepted invitation if the user is no longer a member", %{
      user: user,
      jury: jury
    } do
      founder = VotaSanremo.Accounts.get_user!(jury.founder)
      old = jury_invite_fixture(%{user_id: user.id, jury_id: jury.id, status: :accepted})
      assert {:ok, new} = Juries.invite_member(jury, founder, user)
      assert new.id != old.id
      assert new.status == :pending
      assert Juries.accept_invite(old) == nil
    end

    test "invitations reject non-founders, members and pending duplicates", %{
      user: user,
      jury: jury
    } do
      founder = VotaSanremo.Accounts.get_user!(jury.founder)
      assert {:error, :not_authorized} = Juries.invite_member(jury, user, founder)
      assert {:error, :self_invite} = Juries.invite_member(jury, founder, founder)
      assert {:ok, _} = Juries.invite_member(jury, founder, user)
      assert {:error, :already_invited} = Juries.invite_member(jury, founder, user)
      assert {:ok, _} = Juries.add_member(jury, user)
      assert {:error, :already_member} = Juries.invite_member(jury, founder, user)
    end

    test "an invitation cannot be sent to a deleted user", %{user: user, jury: jury} do
      founder = VotaSanremo.Accounts.get_user!(jury.founder)
      VotaSanremo.Repo.delete!(user)
      assert {:error, :user_not_found} = Juries.invite_member(jury, founder, user)
    end

    test "list_jury_pending_invites/1 returns pending invites for a jury", %{
      user: user,
      jury: jury
    } do
      pending_invite =
        jury_invite_fixture(%{
          user_id: user.id,
          jury_id: jury.id,
          status: :pending
        })

      # Create an accepted invite that shouldn't be returned
      jury_invite_fixture(%{
        jury_id: jury.id,
        status: :accepted
      })

      [invite] = Juries.list_jury_pending_invites(jury)
      assert invite.id == pending_invite.id
      assert invite.user.first_name == user.first_name
    end

    test "list_user_pending_invites/1 returns pending invites for a user", %{
      user: user,
      jury: jury
    } do
      pending_invite =
        jury_invite_fixture(%{
          user_id: user.id,
          jury_id: jury.id,
          status: :pending
        })

      # Create an accepted invite that shouldn't be returned
      jury_invite_fixture(%{
        user_id: user.id,
        status: :accepted
      })

      [invite] = Juries.list_user_pending_invites(user)
      assert invite.id == pending_invite.id
      assert invite.jury.name == jury.name
    end

    test "accept_invite/1 accepts the invite and adds user to jury", %{
      user: user,
      jury: jury
    } do
      invite =
        jury_invite_fixture(%{
          user_id: user.id,
          jury_id: jury.id,
          status: :pending
        })

      assert {:ok, %{invite: accepted_invite}} = Juries.accept_invite(invite)
      assert accepted_invite.status == :accepted

      # Use existing function to check user's juries
      user_juries = Juries.list_member_juries(user)
      assert Enum.any?(user_juries, fn j -> j.id == jury.id end)
    end

    test "accepting rolls back the invitation update if membership insertion fails", %{
      user: user,
      jury: jury
    } do
      invite = jury_invite_fixture(%{user_id: user.id, jury_id: jury.id, status: :pending})
      assert {:ok, _} = Juries.add_member(jury, user)

      assert_raise Ecto.ConstraintError, fn -> Juries.accept_invite(invite) end
      assert Juries.get_jury_invite!(invite.id).status == :pending
      assert Juries.member?(jury, user)
    end

    test "stale pending invitations cannot be accepted or declined again", %{
      user: user,
      jury: jury
    } do
      invite = jury_invite_fixture(%{user_id: user.id, jury_id: jury.id, status: :pending})
      assert {:ok, _} = Juries.decline_invite(invite)
      assert {:error, :not_pending} = Juries.accept_invite(invite)
      assert {:error, :not_pending} = Juries.decline_invite(invite)
      assert Juries.get_jury_invite!(invite.id).status == :declined
      refute Juries.member?(jury, user)
    end

    test "decline_invite/1 declines the invite", %{user: user, jury: jury} do
      invite = jury_invite_fixture(%{user_id: user.id, jury_id: jury.id})

      assert {:ok, declined_invite} = Juries.decline_invite(invite)
      assert declined_invite.status == :declined

      # Use existing function to check user's juries
      user_juries = Juries.list_member_juries(user)
      refute Enum.any?(user_juries, fn j -> j.id == jury.id end)
    end

    test "deliver_user_invite/2 delivers the invite email", %{user: user} do
      {:ok, email} =
        Juries.deliver_user_invite(user, %{
          jury_name: "someJury",
          accept_url: "acceptUrl",
          decline_url: "declineUrl",
          my_invites_url: "myInvitesUrl"
        })

      {accept_url, decline_url} = extract_urls_from_invite_email(email)
      assert accept_url == "acceptUrl"
      assert decline_url == "declineUrl"
    end
  end

  defp extract_urls_from_invite_email(email) do
    %{
      provider_options: %{
        params: %{accept_url: accept_url, decline_url: decline_url}
      }
    } = email

    {accept_url, decline_url}
  end
end
