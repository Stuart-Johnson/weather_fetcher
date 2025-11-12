require "test_helper"

class WeatherServiceOpenweatherTest < ActiveSupport::TestCase
  setup do
    Rails.cache = ActiveSupport::Cache::MemoryStore.new
    Rails.cache.clear

    @zip = "90210"
    @api_key = Rails.application.credentials.dig(:openweather, :api_key)
  end

  teardown do
    Rails.cache.clear
  end

  test "parses OWM response and caches it" do
    stub_owm(@zip, status: 200, body: owm_body)

    first = WeatherService.call(zip: @zip)
    assert_equal false, first.from_cache
    assert_equal "Beverly Hills, US", first.location
    assert_in_delta 72.5, first.current_temp, 0.1

    WebMock.reset!
    second = WeatherService.call(zip: @zip)
    assert_equal true, second.from_cache
    assert_equal first.fetched_at, second.fetched_at
  end

  test "handles invalid zip (404)" do
    stub_owm(@zip, status: 404, body: '{"cod":"404","message":"city not found"}')
    assert_raises(RuntimeError, "ZIP not found") { WeatherService.call(zip: @zip) }
  end

  private

  def stub_owm(zip, status:, body:)
    url = "https://api.openweathermap.org/data/2.5/weather?zip=#{zip},US&appid=#{@api_key}&units=imperial"
    stub_request(:get, url).to_return(status: status, body: body, headers: { "Content-Type" => "application/json" })
  end

  def owm_body
    <<~JSON
      {
        "name": "Beverly Hills",
        "sys": { "country": "US" },
        "main": { "temp": 72.5, "temp_min": 68.2, "temp_max": 76.1 },
        "weather": [{ "description": "clear sky" }]
      }
    JSON
  end
end
