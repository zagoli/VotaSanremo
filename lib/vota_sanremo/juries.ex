defmodule VotaSanremo.Juries do
  @moduledoc """
  The Juries context.
  """

  import Ecto.Query, warn: false
  alias VotaSanremo.Repo

  alias VotaSanremo.Juries.Jury
  alias VotaSanremo.Accounts.User
  alias VotaSanremo.Juries.JuriesComposition
  alias Ecto.Multi

  @doc """
  Returns the list of juries.

  ## Examples

      iex> list_juries()
      [%Jury{}, ...]

  """
  def list_juries do
    Repo.all(Jury)
  end

  @doc """
  Returns the list of the ten juries with most members, ordered by the number of members in a decreasing order.
  If there are less than ten juries, returns all the juries.

  ## Examples

      iex> list_top_juries()
      [%{jury: %Jury{}, member_count: 10}, ...]
  """
  def list_top_juries do
    Jury
    |> join(:left, [j], jc in JuriesComposition, on: jc.jury_id == j.id)
    |> group_by([j], j.id)
    |> select([j, jc], %{
      jury: j,
      member_count: fragment("count (?) as member_count", jc.jury_id)
    })
    |> order_by(fragment("member_count DESC"))
    |> limit(10)
    |> Repo.all()
  end

  @doc """
  Returns the juries founded by a user.

  ## Examples

      iex> list_founded_juries(user)
      [%Jury{}, ...]
  """
  def list_founded_juries(user = %User{}) do
    Jury
    |> where(founder: ^user.id)
    |> Repo.all()
  end

  @doc """
  Returns the juries the user is a member of.

  ## Examples

      iex> list_member_juries(user)
      [%Jury{}, ...]
  """
  def list_member_juries(user = %User{}) do
    %User{juries: juries} = User |> Repo.get(user.id) |> Repo.preload(:juries)
    juries
  end

  @doc """
  Gets a single jury.

  Raises `Ecto.NoResultsError` if the Jury does not exist.

  ## Examples

      iex> get_jury!(123)
      %Jury{}

      iex> get_jury!(456)
      ** (Ecto.NoResultsError)

  """
  def get_jury!(id), do: Repo.get!(Jury, id)

  @doc """
  Gets a single jury.

  ## Examples

      iex> get_jury(123)
      %Jury{}

      iex> get_jury(456)
      nil

  """
  def get_jury(id), do: Repo.get(Jury, id)

  @doc """
  Gets a single jury with its members.

  ## Examples

      iex> get_jury_with_members(1)
      %Jury{members: [%User{}, ...]}

      iex> get_jury_with_members(-1)
      nil
  """
  def get_jury_with_members(id) do
    Repo.get(Jury, id) |> Repo.preload(:members)
  end

  @doc """
  Creates a jury.

  ## Examples

      iex> create_jury(%{name: value, founder: 1})
      {:ok, %Jury{}}

      iex> create_jury(%{name: bad_value, founder: -1})
      {:error, %Ecto.Changeset{}}

  """
  def create_jury(attrs \\ %{}) do
    %Jury{}
    |> Jury.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Adds a member to a jury.

  ## Examples

      iex> add_member(jury, user)
      {:ok, %JuriesComposition{}}

      iex> add_member(jury, bad_user)
      {:error, %Ecto.Changeset{}}

  """
  def add_member(%Jury{} = jury, %User{} = user) do
    %JuriesComposition{jury: jury, user: user}
    |> Repo.insert()
  end

  @doc """
  Removes a member from a jury.
  If the user is not a member of the jury, nothing happens.
  """
  def remove_member(%Jury{} = jury, %User{} = user) do
    JuriesComposition
    |> where([jc], jc.jury_id == ^jury.id and jc.user_id == ^user.id)
    |> Repo.delete_all()
  end

  @doc """
  Updates a jury.

  ## Examples

      iex> update_jury(jury, %{field: new_value})
      {:ok, %Jury{}}

      iex> update_jury(jury, %{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def update_jury(%Jury{} = jury, attrs) do
    jury
    |> Jury.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a jury.

  ## Examples

      iex> delete_jury(jury)
      {:ok, %Jury{}}

      iex> delete_jury(jury)
      {:error, %Ecto.Changeset{}}

  """
  def delete_jury(%Jury{} = jury) do
    Repo.delete(jury)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking jury changes.

  ## Examples

      iex> change_jury(jury)
      %Ecto.Changeset{data: %Jury{}}

  """
  def change_jury(%Jury{} = jury, attrs \\ %{}) do
    Jury.changeset(jury, attrs)
  end

  alias VotaSanremo.Juries.JuryInvite
  alias VotaSanremo.Accounts.UserNotifier

  @doc """
  Returns the list of jury_invites.

  ## Examples

      iex> list_jury_invites()
      [%JuryInvite{}, ...]

  """
  def list_jury_invites do
    Repo.all(JuryInvite)
  end

  @doc """
  Gets a single jury_invite.

  Returns nil if the Jury invite does not exist.

  ## Examples

      iex> get_jury_invite!(123)
      %JuryInvite{}

      iex> get_jury_invite!(456)
      nil

  """
  def get_jury_invite!(id), do: Repo.get!(JuryInvite, id)

  def get_jury_invite_by_jury_and_user(%Jury{} = jury, %User{} = user) do
    JuryInvite
    |> where([ji], ji.jury_id == ^jury.id and ji.user_id == ^user.id)
    |> Repo.one()
  end

  @doc """
  Creates a jury_invite.

  ## Examples

      iex> create_jury_invite(%{field: value})
      {:ok, %JuryInvite{}}

      iex> create_jury_invite(%{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def create_jury_invite(attrs \\ %{}) do
    %JuryInvite{}
    |> JuryInvite.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Invites a user on behalf of the founder, replacing an inactive invite.
  """
  def invite_member(%Jury{} = jury, %User{} = founder, %User{} = user) do
    Multi.new()
    |> Multi.run(:jury, fn repo, _changes ->
      locked_jury = lock_jury(repo, jury.id)

      cond do
        is_nil(locked_jury) or locked_jury.founder != founder.id ->
          {:error, :not_authorized}

        user.id == founder.id ->
          {:error, :self_invite}

        is_nil(repo.get(User, user.id)) ->
          {:error, :user_not_found}

        member?(locked_jury, user) ->
          {:error, :already_member}

        true ->
          {:ok, locked_jury}
      end
    end)
    |> Multi.run(:previous_invite, fn repo, %{jury: locked_jury} ->
      case get_jury_invite_by_jury_and_user(locked_jury, user) do
        %JuryInvite{status: status} = invite when status in [:declined, :accepted] ->
          repo.delete(invite)

        %JuryInvite{} ->
          {:error, :already_invited}

        nil ->
          {:ok, nil}
      end
    end)
    |> Multi.insert(
      :invite,
      JuryInvite.changeset(%JuryInvite{}, %{jury_id: jury.id, user_id: user.id, status: :pending})
    )
    |> Repo.transaction()
    |> case do
      {:ok, %{invite: invite}} -> {:ok, invite}
      {:error, _operation, reason, _changes} -> {:error, reason}
    end
  end

  @doc """
  Updates a jury_invite.

  ## Examples

      iex> update_jury_invite(jury_invite, %{field: new_value})
      {:ok, %JuryInvite{}}

      iex> update_jury_invite(jury_invite, %{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def update_jury_invite(%JuryInvite{} = jury_invite, attrs) do
    jury_invite
    |> JuryInvite.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a jury_invite.

  ## Examples

      iex> delete_jury_invite(jury_invite)
      {:ok, %JuryInvite{}}

      iex> delete_jury_invite(jury_invite)
      {:error, %Ecto.Changeset{}}

  """
  def delete_jury_invite(%JuryInvite{} = jury_invite) do
    Repo.delete(jury_invite)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking jury_invite changes.

  ## Examples

      iex> change_jury_invite(jury_invite)
      %Ecto.Changeset{data: %JuryInvite{}}

  """
  def change_jury_invite(%JuryInvite{} = jury_invite, attrs \\ %{}) do
    JuryInvite.changeset(jury_invite, attrs)
  end

  @doc """
  Returns the list of pending invites for a jury.

  ## Examples

      iex> list_jury_pending_invites(jury)
      [%JuryInvite{}, ...]
  """
  def list_jury_pending_invites(%Jury{} = jury) do
    JuryInvite
    |> where([ji], ji.jury_id == ^jury.id and ji.status == :pending)
    |> preload(:user)
    |> Repo.all()
  end

  @doc """
  Returns the list of pending invites for a user.

  ## Examples

      iex> list_user_pending_invites(user)
      [%JuryInvite{}, ...]
  """
  def list_user_pending_invites(%User{} = user) do
    JuryInvite
    |> where([ji], ji.user_id == ^user.id and ji.status == :pending)
    |> preload(:jury)
    |> Repo.all()
  end

  @doc """
  Accepts a jury invite and adds the invited user to the jury.
  Only pending invites can be accepted, other statuses are ignored.

  ## Examples

      iex> accept_invite(%JuryInvite{status: :pending})
      {:ok, %{invite: %JuryInvite{status: :accepted}, membership: %JuriesComposition{}}}

      iex> accept_invite(%JuryInvite{status: :declined})
      nil
  """
  def accept_invite(%JuryInvite{status: :pending} = invite) do
    invite
    |> pending_invite_multi()
    |> Multi.update(:invite, fn %{pending_invite: current} ->
      change_jury_invite(current, %{status: :accepted})
    end)
    |> Multi.run(:membership, fn repo, %{invite: updated} ->
      jury = repo.get!(Jury, updated.jury_id)
      user = repo.get!(User, updated.user_id)
      repo.insert(%JuriesComposition{jury: jury, user: user})
    end)
    |> Repo.transaction()
    |> case do
      {:ok, %{invite: updated, membership: membership}} ->
        {:ok, %{invite: updated, membership: membership}}

      {:error, _operation, reason, _changes} ->
        {:error, reason}
    end
  end

  def accept_invite(_invite), do: nil

  @doc """
  Declines a jury invite.
  Only pending invites can be declined, other statuses are ignored.

  ## Examples

      iex> decline_invite(%JuryInvite{status: :pending})
      {:ok, %JuryInvite{status: :declined}}

      iex> decline_invite(%JuryInvite{status: :accepted})
      nil
  """
  def decline_invite(%JuryInvite{status: :pending} = invite) do
    invite
    |> pending_invite_multi()
    |> Multi.update(:invite, fn %{pending_invite: current} ->
      change_jury_invite(current, %{status: :declined})
    end)
    |> Repo.transaction()
    |> case do
      {:ok, %{invite: updated}} -> {:ok, updated}
      {:error, _operation, reason, _changes} -> {:error, reason}
    end
  end

  def decline_invite(_invite), do: nil

  @doc """
  Removes a member from a jury, and deletes the jury invite.


  ## Examples

      iex> member_exit(jury, user)
      :ok

      iex> member_exit(jury, bad_user)
      :error
  """
  def member_exit(%Jury{} = jury, %User{} = user) do
    invite_query = from ji in JuryInvite, where: ji.jury_id == ^jury.id and ji.user_id == ^user.id

    membership_query =
      from jc in JuriesComposition, where: jc.jury_id == ^jury.id and jc.user_id == ^user.id

    Multi.new()
    |> Multi.run(:jury, fn repo, _changes -> {:ok, lock_jury(repo, jury.id)} end)
    |> Multi.run(:membership, fn repo, _changes ->
      case repo.delete_all(membership_query) do
        {1, _} -> {:ok, :removed}
        _ -> {:error, :not_member}
      end
    end)
    |> Multi.delete_all(:invites, invite_query)
    |> Repo.transaction()
    |> case do
      {:ok, _changes} -> :ok
      {:error, _operation, _reason, _changes} -> :error
    end
  end

  defp pending_invite_multi(invite) do
    Multi.new()
    |> Multi.run(:jury, fn repo, _changes -> {:ok, lock_jury(repo, invite.jury_id)} end)
    |> Multi.run(:pending_invite, fn repo, _changes ->
      case repo.get(JuryInvite, invite.id) do
        %JuryInvite{status: :pending} = current -> {:ok, current}
        _ -> {:error, :not_pending}
      end
    end)
  end

  defp lock_jury(repo, id) do
    Jury |> where([j], j.id == ^id) |> lock("FOR UPDATE") |> repo.one()
  end

  @doc """
  Checks if a user is a member of a jury.
  """
  def member?(%Jury{} = jury, %User{} = user) do
    result =
      JuriesComposition
      |> where([jc], jc.jury_id == ^jury.id and jc.user_id == ^user.id)
      |> Repo.one()

    result != nil
  end

  def deliver_user_invite(%User{} = user, params) when is_map(params) do
    UserNotifier.deliver_user_invite(user, params)
  end
end
