require "ostruct"
require "json"

class WeatherService
  BASE_URL = "https://api.openweathermap.org/data/2.5/weather"
  TTL      = 30.minutes
  COUNTRY  = "US"
  UNITS    = "imperial"

  def self.call(zip:)
    new(zip).call
  end

  def initialize(zip)
    @zip = zip
  end

  def call
    key = "weather:#{@zip}"
    from_cache = Rails.cache.exist?(key)

    data = Rails.cache.fetch(key, expires_in: 30.minutes) do
      fetch_from_api
    end

    OpenStruct.new(data.merge(from_cache: from_cache))
  end

  private

  def api_key
    Rails.application.credentials.dig(:openweather, :api_key)
  end

  def fetch_from_api
    raise "Missing OPENWEATHER_API_KEY" if api_key.blank?

    url = "#{BASE_URL}?zip=#{@zip},#{COUNTRY}&appid=#{api_key}&units=#{UNITS}"

    body, status = http_get(url)

    if status == 404
      raise "ZIP not found"
    elsif status >= 400
      raise "OpenWeatherMap error (status #{status})"
    end

    json = JSON.parse(body)

    {
      zip: @zip,
      location: [ json.dig("name"), json.dig("sys", "country") ].compact.join(", "),
      current_temp: safe_float(json.dig("main", "temp")),
      high:         safe_float(json.dig("main", "temp_max")),
      low:          safe_float(json.dig("main", "temp_min")),
      description:  Array(json["weather"]).first&.dig("description")&.to_s&.capitalize,
      fetched_at:   Time.current
    }
  end

  def safe_float(val)
    val.nil? ? nil : val.to_f.round(1)
  end

  def http_get(url)
    resp = Faraday.new(request: { timeout: 5, open_timeout: 3 }).get(url)
    [ resp.body, resp.status ]
  end
end
