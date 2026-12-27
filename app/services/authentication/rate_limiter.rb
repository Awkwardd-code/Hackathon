module Authentication
  class RateLimiter
    def self.allow?(key:, limit:, window:)
      now = Time.current
      window_started_at = Time.at((now.to_i / window.to_i) * window.to_i).utc
      digest = Cryptography.digest("#{window_started_at.to_i}:#{key}")
      filter = { "key_digest" => digest }
      update = {
        "$inc" => { "attempts" => 1 },
        "$setOnInsert" => {
          "key_digest" => digest,
          "window_started_at" => window_started_at,
          "expires_at" => window_started_at + (window * 2)
        }
      }

      bucket = AuthenticationRateLimit.collection.find_one_and_update(
        filter,
        update,
        upsert: true,
        return_document: :after
      )
      bucket.fetch("attempts") <= limit
    rescue Mongo::Error::OperationFailure => error
      raise unless error.code == 11_000

      bucket = AuthenticationRateLimit.collection.find_one_and_update(
        filter,
        { "$inc" => { "attempts" => 1 } },
        return_document: :after
      )
      bucket.fetch("attempts") <= limit
    end
  end
end
