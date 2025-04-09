class DriverSubscriptionWorker
    include Sidekiq::Worker
    #sidekiq_options queue: 'driver_subscription'
  
    def perform(driver_id, company_id, service_provider_id)
      driver = Driver.find_by(id: driver_id)
      if driver
        driver.driver_subscription([company_id, service_provider_id])
      else
        Rails.logger.warn "DriverSubscriptionWorker: Driver with ID #{driver_id} not found."
      end
    end
  end