defmodule Pip.Secrets do
  @moduledoc "Utilities to encrypt/decrypt maps for credentials using AES-256-GCM.

  Requires environment variable `PIP_SECRETS_KEY` which must be base64 of 32 bytes.
  "

  @key_env "PIP_SECRETS_KEY"

  @spec key() :: binary()
  def key do
    case System.get_env(@key_env) do
      nil -> raise "#{@key_env} is not set"
      b64 -> Base.decode64!(b64)
    end
  end

  @doc "Encrypt an arbitrary map. Returns base64 string of iv<>tag<>ciphertext."
  def encrypt_map(map) when is_map(map) do
    plaintext = :erlang.term_to_binary(map)
    encrypt(plaintext)
  end

  @doc "Decrypt string produced by `encrypt_map/1` back to map."
  def decrypt_map(b64) when is_binary(b64) do
    plaintext = decrypt(b64)
    :erlang.binary_to_term(plaintext)
  end

  defp encrypt(plaintext) when is_binary(plaintext) do
    key = key()
    iv = :crypto.strong_rand_bytes(12)
    {ciphertext, tag} = :crypto.crypto_one_time_aead(:aes_256_gcm, key, iv, plaintext, "", true)
    (iv <> tag <> ciphertext) |> Base.encode64()
  end

  defp decrypt(b64) when is_binary(b64) do
    key = key()
    bin = Base.decode64!(b64)
    <<iv::binary-12, tag::binary-16, ciphertext::binary>> = bin
    :crypto.crypto_one_time_aead(:aes_256_gcm, key, iv, ciphertext, "", tag, false)
  end
end
