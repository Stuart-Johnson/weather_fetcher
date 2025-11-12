require "test_helper"

class ForecastsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @zip = "90210"
    @api_key = Rails.application.credentials.dig(:openweather, :api_key)
  end

  test "should get new" do
    get new_forecast_url
    assert_response :success
    assert_select "form"
  end

  test "should redirect to show on valid zip" do
    post forecasts_url, params: { forecast: { address: @zip } }
    assert_redirected_to forecast_path(@zip)
  end

  test "show renders with stubbed weather data" do
    stub_owm(@zip, status: 200, body: owm_body)

    get forecast_url(@zip)
    assert_response :success

    assert_select "h1", /#{@zip}|Beverly Hills/
    assert_select "li", /Current temperature/
  end

  test "show handles invalid zip and redirects with alert" do
    stub_owm(@zip, status: 404, body: '{"cod":"404","message":"city not found"}')

    get forecast_url(@zip)
    assert_redirected_to new_forecast_path
    follow_redirect!
    assert_select "p", /Could not fetch weather: ZIP not found/
  end

  private

  def stub_owm(zip, status:, body:)
    url = "https://api.openweathermap.org/data/2.5/weather" \
          "?zip=#{zip},US&appid=#{@api_key}&units=imperial"
    stub_request(:get, url)
      .to_return(status: status,
                 body: body,
                 headers: { "Content-Type" => "application/json" })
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
