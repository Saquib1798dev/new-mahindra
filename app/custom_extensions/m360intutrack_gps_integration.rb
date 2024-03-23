class M360intutrackGpsIntegration < IntutrackGpsIntegration
  def send_dispatch_event(challan)
    Challan.transaction do
      super
      M360unifiedGpsIntegration::Dispatch.new(challan).send_later(:transmit)
    end
  end
  def send_delivery_event(challan)
    Challan.transaction do
      super
      M360unifiedGpsIntegration::Delivery.new(challan).send_later(:transmit) if challan.dispatch_date > "2020-09-04 15:45:30 +0530".to_datetime
    end
  end
end
