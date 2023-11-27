module Admin::ServicesHelper
  def setup_service(service)
    service.tap { |service|
      size = 3 - service.service_options.size
      size.times { service.service_options.build }
    }
  end
end
