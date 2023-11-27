module Mobile
  class AutoCompletesController < MobileController
    def driver_name
      service_provider = ServiceProvider.find_by_id(params[:service_provider_id])
      if service_provider
        suggested_drivers = service_provider.find_drivers_like(params[:term])
        render json: suggested_drivers.map(&:autocomplete_data)
      else
        render nothing: true, status: 200
      end
    end
  end
end

