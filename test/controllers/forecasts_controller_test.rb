require "test_helper"

class ForecastsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @zip = "90210"
    @api_key = Rails.application.credentials.dig(:openweather, :api_key)
  end

  test "should get new" do
    get new_forecast_url
    assert_response :success
    assert_select "form[action='#{forecasts_path}'][method='post']"
    assert_select "input[name='forecast[address]']"
    assert_select "input[type='submit'][value='Get Forecast']"
  end

  test "should redirect to show on valid zip" do
    post forecasts_url, params: { forecast: { address: @zip } }
    assert_redirected_to forecast_path(@zip)
  end

  test "should render new on invalid input with bootstrap alert" do
    post forecasts_url, params: { forecast: { address: "no zip" } }
    assert_response :unprocessable_entity
    assert_select ".alert.alert-danger", /Please enter a valid/
  end

  test "should get show and render forecast details" do
    stub_owm(@zip, status: 200, body: owm_body)

    get forecast_url(@zip)
    assert_response :success
    assert_select "h2", /Forecast for/
    assert_select ".badge", minimum: 1
    assert_select "ul.list-group li.list-group-item", text: /Current temperature/
  end

  test "handles invalid zip with redirect and alert" do
    stub_owm(@zip, status: 404, body: '{"cod":"404","message":"city not found"}')

    get forecast_url(@zip)
    assert_redirected_to new_forecast_path
    follow_redirect!
    assert_select ".alert.alert-danger", /Could not fetch weather: ZIP not found/
  end

  private

  def stub_owm(zip, status:, body:)
    url = "https://api.openweathermap.org/data/2.5/weather?zip=#{zip},US&appid=#{@api_key}&units=imperial"
    stub_request(:get, url).to_return(status: status, body: body, headers: { "Content-Type" => "application/json" })
  end

  def owm_body
    <<~JSON
      { "name": "Beverly Hills", "sys": { "country": "US" },
        "main": { "temp": 72.5, "temp_min": 68.2, "temp_max": 76.1 },
        "weather": [{ "description": "clear sky" }] }
    JSON
  end
end
