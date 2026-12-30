defmodule SignDict.Services.EntryVideoLoader do
  import Ecto.Query

  alias SignDict.Entry
  alias SignDict.Permalink
  alias SignDict.Repo
  alias SignDict.Video

  def load_videos_for_entry(conn, id: entry_id, video_id: video_id, filter_videos: should_filter) do
    result = load_videos_for_entry(conn, id: entry_id, video_id: video_id)

    if should_filter do
      Map.merge(result, %{videos: filter_videos(result)})
    else
      result
    end
  end

  def load_videos_for_entry(conn, id: entry_id, video_id: video_id) do
    result = do_load_entry_and_videos(entry_id, conn.host, conn.assigns.current_user)
    video = do_load_video(%{video_id: video_id, videos: result.videos})
    Map.merge(result, %{conn: conn, video: video})
  end

  def load_videos_for_entry(conn, id: entry_id, filter_videos: should_filter) do
    result = load_videos_for_entry(conn, id: entry_id)

    if should_filter do
      Map.merge(result, %{videos: filter_videos(result)})
    else
      result
    end
  end

  def load_videos_for_entry(conn, id: entry_id) do
    result = do_load_entry_and_videos(entry_id, conn.host, conn.assigns.current_user)

    video =
      if !is_nil(result[:entry]) do
        do_load_voted_video(%{voted: result.voted, videos: result.videos})
      end

    Map.merge(result, %{conn: conn, video: video})
  end

  defp filter_videos(%{video: source_video, videos: videos}) do
    Enum.filter(videos, fn video ->
      video.id != source_video.id
    end)
  end

  # Only published videos of the entry may be shown. Any other video
  # (not yet published, rejected, deleted or from another entry) is
  # treated as if it does not exist.
  defp do_load_video(%{video_id: video_id, videos: videos}) do
    find_video(videos, video_id)
  end

  defp do_load_voted_video(%{voted: %{id: video_id}, videos: videos = [_ | _]})
       when not is_nil(video_id) do
    find_video(videos, video_id) || List.first(videos)
  end

  defp do_load_voted_video(%{videos: videos = [_ | _]}) do
    List.first(videos)
  end

  defp do_load_voted_video(_args) do
    nil
  end

  defp find_video(videos, video_id) do
    video_id = to_string(video_id)
    Enum.find(videos, fn video -> Integer.to_string(video.id) == video_id end)
  end

  def do_load_entry_and_videos(entry_id, domain, current_user) do
    entry_id
    |> load_entry(domain)
    |> do_fetch_videos_for_entry(current_user)
  end

  # An id that can't be cast can't belong to an entry, so it is
  # handled like any other entry that does not exist.
  defp load_entry(entry_id, domain) do
    case Permalink.cast(entry_id) do
      {:ok, id} ->
        query =
          from(entry in Entry,
            join: domain in assoc(entry, :domains),
            where: domain.domain == ^domain
          )

        query
        |> Entry.with_language()
        |> Repo.get(id)

      :error ->
        nil
    end
  end

  defp do_fetch_videos_for_entry(entry, _current_user) when is_nil(entry) do
    %{entry: nil, videos: []}
  end

  defp do_fetch_videos_for_entry(entry, current_user) do
    video_query = Video.ordered_by_vote_for_entry(entry)
    videos = video_query |> Repo.all() |> Repo.preload(:user)
    voted = Entry.voted_video(entry, current_user)
    %{entry: entry, videos: videos, voted: voted}
  end
end
