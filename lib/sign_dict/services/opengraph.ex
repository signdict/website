defprotocol SignDict.Services.OpenGraph do
  def to_metadata(model, sub_model)
end

defimpl SignDict.Services.OpenGraph, for: SignDict.User do
  use Gettext, backend: SignDictWeb.Gettext

  def to_metadata(user, _sub_model) do
    thumbnail_url = SignDict.User.avatar_url(user)

    description =
      String.trim(
        gettext(
          """
             %{user} is a user on SignDict, a sign language dictionary.
          """,
          user: user.name
        )
      )

    %{
      "og:image" => thumbnail_url,
      "og:image:secure_url" => String.replace(thumbnail_url, "http://", "https://"),
      "og:description" => description,
      "twitter:card" => "summary",
      "twitter:site" => "@SignDict",
      "twitter:description" => description,
      "twitter:image" => String.replace(thumbnail_url, "http://", "https://")
    }
  end
end

defimpl SignDict.Services.OpenGraph, for: SignDict.Entry do
  use Gettext, backend: SignDictWeb.Gettext

  def to_metadata(entry, video) do
    # Missing values (e.g. a video without a thumbnail) are dropped,
    # so the defaults from SignDict.OpengraphTags are used instead.
    %{
      "og:description" => description(entry, video),
      "og:image" => video.thumbnail_url,
      "og:image:secure_url" => secure_url(video.thumbnail_url),
      "og:type" => "video.other",
      "og:video:url" => video.video_url,
      "og:video:secure_url" => video.video_url,
      "og:video:type" => "video/mp4",
      "og:video:width" => 1280,
      "og:video:height" => 720,
      "twitter:card" => "player",
      "twitter:site" => "@SignDict",
      "twitter:description" => description(entry, video),
      "twitter:image" => video.thumbnail_url,
      "twitter:player" =>
        secure_url(
          SignDictWeb.Router.Helpers.embed_video_url(SignDictWeb.Endpoint, :show, entry, video)
        ),
      "twitter:player:width" => 480,
      "twitter:player:height" => 350
    }
    |> Map.reject(fn {_key, value} -> is_nil(value) end)
  end

  defp description(entry, video) do
    description =
      gettext(
        """
        This video shows the sign of "%{sign}". See more Signs on SignDict.org,
        your sign language dictionary.
        License: %{license} %{copyright}
        """,
        sign: entry.text,
        license: video.license,
        copyright: copyright(video)
      )

    description
    |> String.replace("\n", " ")
    |> String.trim()
  end

  defp copyright(video) do
    if String.length(video.copyright || "") > 0 do
      gettext(
        "by %{copyright} - %{username}",
        copyright: video.copyright,
        username: video.user.name
      )
    else
      gettext("by %{copyright}", copyright: video.user.name)
    end
  end

  defp secure_url(nil), do: nil

  defp secure_url(url) do
    String.replace(url, "http://", "https://")
  end
end

defimpl SignDict.Services.OpenGraph, for: SignDict.List do
  use Gettext, backend: SignDictWeb.Gettext

  def to_metadata(list, _sub_model) do
    description =
      String.trim(
        gettext(
          """
             %{list} is a collection of signs in SignDict, a sign language dictionary.
          """,
          list: list.name
        )
      )

    %{
      "og:description" => description,
      "twitter:card" => "summary",
      "twitter:site" => "@SignDict",
      "twitter:description" => description
    }
  end
end
