require "test_helper"

class ForecastsControllerTest < ActionDispatch::IntegrationTest
  test "should redirect to show on valid zip" do
    post forecasts_url, params: { forecast: { address: "29407" } }
    assert_redirected_to forecast_path("29407")
  end

  test "should render new on invalid input" do
    post forecasts_url, params: { forecast: { address: "no zip here" } }
    assert_response :unprocessable_entity
    assert_select "p", /Please enter a valid/
  end

  test "should get show and assign forecast" do
    get forecast_url("29407")
    assert_response :success
    assert_select "h1", /29407/
    assert_select "li", /Current temperature/
  end
end
