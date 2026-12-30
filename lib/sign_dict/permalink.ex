defmodule SignDict.Permalink do
  @behaviour Ecto.Type

  # The id columns in production are 4 byte integers. Postgrex raises an
  # error for anything bigger, so those ids are rejected while casting.
  @max_id 2_147_483_647

  def type, do: :id

  def cast(binary) when is_binary(binary) do
    case Integer.parse(binary) do
      {int, _} when int > 0 and int <= @max_id -> {:ok, int}
      _ -> :error
    end
  end

  def cast(integer) when is_integer(integer) and integer <= @max_id do
    {:ok, integer}
  end

  def cast(_) do
    :error
  end

  def dump(integer) when is_integer(integer) do
    {:ok, integer}
  end

  def load(integer) when is_integer(integer) do
    {:ok, integer}
  end

  def to_permalink(id, string) do
    "#{id}-#{cleanup_string(string)}"
  end

  defp cleanup_string(string) do
    (string || "")
    |> String.downcase()
    |> String.replace(~r/[^\w-]+/u, "-")
    |> String.replace(~r/-$/, "")
  end

  def embed_as(_), do: :self

  def equal?(left, right), do: left == right
end
