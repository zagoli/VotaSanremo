defmodule VotaSanremoWeb.ManageEditionsLiveTest do
  use VotaSanremoWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import VotaSanremo.EditionsFixtures
  import VotaSanremo.EveningsFixtures
  alias VotaSanremo.Editions

  defp setup_editions(_) do
    %{id: edition_1_id} = edition_fixture()
    %{id: edition_2_id} = edition_fixture()
    evening_fixture(%{edition_id: edition_1_id, number: 1, date: ~D[2034-04-09]})
    evening_fixture(%{edition_id: edition_1_id, number: 2, date: ~D[2034-04-10]})
    evening_fixture(%{edition_id: edition_2_id, number: 1, date: ~D[2034-04-11]})
    %{editions: Editions.list_editions_with_evenings()}
  end

  describe "Manage editions" do
    setup [:register_and_log_in_admin, :setup_editions]

    test "The page contains the current editions", %{conn: conn, editions: editions} do
      {:ok, _live, html} = live(conn, ~p"/admin/editions")

      Enum.each(editions, fn edition ->
        assert html =~ edition.name
        assert html =~ Date.to_string(edition.start_date)
        assert html =~ Date.to_string(edition.end_date)
      end)
    end

    test "Every edition has a list of evenings", %{conn: conn, editions: editions} do
      {:ok, live, _html} = live(conn, ~p"/admin/editions")

      Enum.each(editions, fn edition ->
        Enum.each(edition.evenings, fn evening ->
          assert has_element?(live, "#edition-#{edition.id}-editor", "#{evening.number}")

          assert has_element?(
                   live,
                   "#edition-#{edition.id}-editor",
                   Calendar.strftime(evening.date, "%d/%m/%Y")
                 )

          assert has_element?(
                   live,
                   "#edition-#{edition.id}-editor",
                   Calendar.strftime(evening.votes_start, "%H:%M")
                 )

          assert has_element?(
                   live,
                   "#edition-#{edition.id}-editor",
                   Calendar.strftime(evening.votes_end, "%H:%M")
                 )
        end)
      end)
    end

    test "It is possible to edit an edition name", %{conn: conn, editions: [edition | _]} do
      {:ok, live, _html} = live(conn, ~p"/admin/editions")
      new_name = "New name"

      form(live, "#edition-#{edition.id}-editor form", edition: %{name: new_name})
      |> render_submit()

      # The parent updates and then we check
      assert render(live) =~ new_name
    end

    test "It is possible to edit an edition start and end date", %{
      conn: conn,
      editions: [edition | _]
    } do
      {:ok, live, _html} = live(conn, ~p"/admin/editions")

      # Start date
      new_start_date = ~D[2024-04-01]

      form(live, "#edition-#{edition.id}-editor form", edition: %{start_date: new_start_date})
      |> render_submit()

      assert render(live) =~ Date.to_string(new_start_date)

      # End date
      new_end_date = ~D[2024-04-30]

      form(live, "#edition-#{edition.id}-editor form", edition: %{end_date: new_end_date})
      |> render_submit()

      assert render(live) =~ Date.to_string(new_end_date)
    end

    test "It is possible to delete an edition", %{conn: conn, editions: [edition | _]} do
      {:ok, live, _html} = live(conn, ~p"/admin/editions")

      live
      |> element("#edition-#{edition.id}-editor button[title='delete edition']")
      |> render_click()

      refute render(live) =~ edition.name
    end

    test "It is possible to create a new edition", %{
      conn: conn
    } do
      {:ok, live, _html} = live(conn, ~p"/admin/editions")

      html =
        live
        |> element("button#new-edition")
        |> render_click()

      assert html =~ "New edition"
    end

    test "Adding a new edition still displays the existing editions", %{
      conn: conn,
      editions: editions
    } do
      {:ok, live, _html} = live(conn, ~p"/admin/editions")

      live
      |> element("button#new-edition")
      |> render_click()

      Enum.each(editions, fn edition ->
        assert render(live) =~ edition.name
      end)
    end
  end

  describe "Manage evenings" do
    setup [:register_and_log_in_admin, :setup_editions]

    test "It is possible to add an evening to an edition", %{
      conn: conn,
      editions: editions
    } do
      edition =
        Enum.max_by(
          editions,
          fn edition -> Enum.max_by(edition.evenings, & &1.date, Date).date end,
          Date
        )

      {:ok, live, _html} = live(conn, ~p"/admin/editions")

      button = live |> element("#edition-#{edition.id}-editor button[title='add an evening']")
      render_click(button)
      render_click(button)

      expected_count = Enum.count(edition.evenings) + 2

      updated_edition =
        Editions.list_editions_with_evenings()
        |> Enum.find(&(&1.id == edition.id))

      assert Enum.count(updated_edition.evenings) == expected_count
    end

    test "The first evening uses the edition start date even when other editions have evenings",
         %{conn: conn} do
      edition = edition_fixture(%{start_date: ~D[2030-01-01]})
      {:ok, live, _html} = live(conn, ~p"/admin/editions")

      live
      |> element("#edition-#{edition.id}-editor button[title='add an evening']")
      |> render_click()

      updated_edition = Enum.find(Editions.list_editions_with_evenings(), &(&1.id == edition.id))

      assert [
               %{
                 date: ~D[2030-01-01],
                 votes_start: ~U[2030-01-01 20:00:00Z],
                 votes_end: ~U[2030-01-01 23:30:00Z]
               }
             ] = updated_edition.evenings
    end

    test "The next date follows the latest date in the same edition, not its highest number or another edition",
         %{conn: conn} do
      edition = edition_fixture()
      evening_fixture(%{edition_id: edition.id, number: 1, date: ~D[2031-12-31]})
      evening_fixture(%{edition_id: edition.id, number: 2, date: ~D[2031-01-01]})
      {:ok, live, _html} = live(conn, ~p"/admin/editions")

      live
      |> element("#edition-#{edition.id}-editor button[title='add an evening']")
      |> render_click()

      updated_edition = Enum.find(Editions.list_editions_with_evenings(), &(&1.id == edition.id))
      assert Enum.any?(updated_edition.evenings, &(&1.number == 3 and &1.date == ~D[2032-01-01]))
    end

    test "It is possible to delete an evening", %{
      conn: conn,
      editions: [edition | _]
    } do
      {:ok, live, _html} = live(conn, ~p"/admin/editions")
      evening_to_delete = List.first(edition.evenings)

      query =
        "#edition-#{edition.id}-editor .evenings button[title='delete evening #{evening_to_delete.number}']"

      live
      |> element(query)
      |> render_click()

      refute has_element?(live, query)
    end
  end
end
