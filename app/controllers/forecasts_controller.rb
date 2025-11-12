class ForecastsController < ApplicationController
  def new
  end

  def create
    address = forecast_params[:address].to_s.strip

    zip = address[/\b(\d{5})(?:-\d{4})?\b/, 1]

    if zip.blank?
      flash[:alert] = "Please enter a valid U.S. ZIP code or address containing one."
      render :new, status: :unprocessable_entity
      return
    end

    redirect_to forecast_path(id: zip)
  end

  def show
    zip = params[:id].to_s
    @forecast = WeatherService.call(zip: zip)
  rescue => e
    flash[:alert] = "Could not fetch weather: #{e.message}"
    redirect_to new_forecast_path
  end

  private

  def forecast_params
    params.require(:forecast).permit(:address)
  end
end
