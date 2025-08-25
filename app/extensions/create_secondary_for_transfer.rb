class CreateSecondaryForTransfer

  def create_secondary_lr_for_transfer_order_offline(lr)
    if lr.delivered? && lr.transfer?
      if SidekiqWorker.is_worker_active?(CreateSecondaryLrForTransferOrderWorker)
        CreateSecondaryLrForTransferOrderWorker.perform_async(
          self.class.name,
          self.id,
          lr.id
        )
      else
        send_later(:create_secondary_lr_for_transfer_order, lr)
      end
    end
  end

  def create_secondary_lr_for_transfer_order(lr)
    validate(lr)
    Lr.transaction do
      transfer = build_transfer_lr_attributes(lr)
      transfer.save!
      transfer.generate_invoice_offline

      lr.update_attributes!(:consignee_address_id => nil)
      if SidekiqWorker.is_worker_active?(DeleteRecomputeChargesWorker)
        Rails.logger.info("extensions---DeleteRecomputeChargesWorker---")
        DeleteRecomputeChargesWorker.perform_in(10.seconds, lr.class.name, lr.id)
        Rails.logger.info("extensions---delete_and_recompute_charges---")
      else
        lr.send_later(:delete_and_recompute_charges)
      end
    end
  end

  def test(obj)
    "success"
  end

  private
    def validate(lr)
      raise ShipxException.new("Not a primary consignment", self) if !lr.is_a?(Lr) || lr.requestable
      raise ShipxException.new("Consignment is not delivered", self) unless lr.delivered?
      raise ShipxException.new("Not a transfer consignment", self) unless lr.transfer?
    end

    def build_transfer_lr_attributes(lr)
      Lr.new.tap do |transfer|
        self.class.copied_attributes.each { |attr| transfer.send("#{attr}=", lr.send(attr)) } 
        self.class.mapped_attributes.each { |k, v| transfer.send("#{k}=", lr.send(v)) }
        self.class.default_attributes.each { |k, v| transfer.send("#{k}=", v) }
        lr.lr_contents.map { |content| transfer.lr_contents.build(content.attributes.remove("id", "lr_id")) }
      end
    end

  class << self
    def copied_attributes
       @copied_attributes ||= [:service_provider_id, :shipper_id, :mediator_id,
                                :serving_facility_at_destination_id, :creator_shipper_facility_id, :current_location_facility_id,
                                :request_id, :response_id,
                                :state, :distance, :payment_mode, :consignment_value,
                                :weight, :weight_measure, :weight_updated_manually, 
                                :service_id, :provided_service_option_id, :truck_category_id,
                                :consignee_company_id, :consignee_company_name, :consignee_address_id,
                                :consignee_address_line1, :consignee_address_line2, :consignee_address_line3,
                                :consignee_city, :consignee_state, :consignee_pin,
                                :consignee_email, :consignee_name, :consignee_phone,
                                :is_drop_to_door, :is_pickup_from_door, :is_full_load,
                                :delivered_at, :delivered_to_contact_name, :original_eta]
    end

    def mapped_attributes
      @mapped_attributes ||= Hash.new.tap do |h|
                                h[:created_at] = :delivered_at
                                h[:ready_for_pickup_at] = :delivered_at
                                h[:current_eta] = :delivered_at
                                h[:parent_lr_id] = :id
                                h[:serving_facility_at_origin_id] = :serving_facility_at_destination_id
                                consignor_attributes.each { |attr| h[attr] = attr.to_s.gsub("consignor", "consignee") }
                             end
    end

    def default_attributes
      @default_attributes ||= Hash.new.tap do |h| 
                                h[:should_generate_lr_number] = true 
                                h[:consignor_address_id] = nil 
                              end
    end

    def consignor_attributes
       @consignor_attributes ||= [:consignor_company_id, :consignor_company_name,
                                   :consignor_address_line1, :consignor_address_line2, :consignor_address_line3, 
                                   :consignor_city, :consignor_state, :consignor_pin, 
                                   :consignor_email, :consignor_name, :consignor_phone]
    end
  end
end
