module Mobile
  class PhoneGeolocationsController < ApplicationController
    before_action :redirect_if_not_mobile
    # Does not require login.
    def start
      @phone_geolocation = PhoneGeolocation.new(params[:phone_geolocation])
    end
    def track
      @phone_geolocation = PhoneGeolocation.new(params[:phone_geolocation])
      if (@phone_geolocation.phone_number.present? &&  @phone_geolocation.lat.present? && @phone_geolocation.lng.present?) then 
        @phone_geolocation.save!
      end
      head :ok 
    end
  end
end

