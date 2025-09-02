class M360intutrackGpsIntegration < IntutrackGpsIntegration
  def send_dispatch_event(challan)
    Challan.transaction do
      super
      if SidekiqWorker.is_worker_active?(M360GpsTransmitWorker)
        Rails.logger.info("gps---M360GpsTransmitWorker---in custom extension")
        M360GpsTransmitWorker.perform_in(20.seconds, challan.id)
      else
        M360unifiedGpsIntegration::Dispatch.new(challan).send_later(:transmit)
      end
    end
  end
  def send_delivery_event(challan)
    Challan.transaction do
      super
      if challan.dispatch_date > "2020-09-04 15:45:30 +0530".to_datetime
        if SidekiqWorker.is_worker_active?(M360GpsDeliveryTransmitWorker)
          Rails.logger.info("gps---M360GpsDeliveryTransmitWorker---in custom extension")
          M360GpsDeliveryTransmitWorker.perform_in(20.seconds, challan.id)
        else
          M360unifiedGpsIntegration::Delivery.new(challan).send_later(:transmit)
        end
      end      
    end
  end
end
