class DispatchDateValidation
    def validate_dispatch_date(params)
        event = params[:event]
        if event.present? && event.try(:event_type) == Event::DISPATCHED
            eventable = event.eventable
            return unless eventable.is_a?(Lr) || eventable.is_a?(Manifest)
            dispatch_date = event.occurred_at.to_date
            Rails.logger.info("########## Event: #{event.id} Eventable: #{eventable.id}")
            if eventable.is_a?(Lr)
                lr = eventable
               # active_manifest = lr.active_manifest.presence || lr.outsourced_lr.try(:active_manifest).presence || lr.master_lr.try(:active_manifest)
               # if active_manifest.present? && active_manifest.last_dispatch_event.blank?
               #   trip_dispatch_validation(event, active_manifest)
               # end
                return if lr.active_manifest.present?
                #return if dispatch_date != lr.master_lr.dispatch_date
                return if dispatch_date.blank?
		lr = lr.master_lr
                lr_creation_date = (lr.events.where(event_type: Event::CONFIRMED).try(:first).try(:created_at).presence || lr.lr_date.presence || lr.created_at).to_date
                Rails.logger.info("Dispatch Validation: LR creation #{dispatch_date < lr_creation_date}")
                if dispatch_date < lr_creation_date
                    event.errors.add(:base, "Dispatch date cannot be before LR creation date")
                end
                Rails.logger.info("Dispatch Validation: LR Invoice creation #{lr.consignment_invoice.detect{|ci| ci.try(:invoice_date).present? && ci.try(:invoice_date) > lr_creation_date }.present?}")
                if lr.consignment_invoice.detect{|ci| ci.try(:invoice_date).present? && ci.try(:invoice_date) > lr_creation_date }.present?
                    #event.errors.add(:base, "Invoice Date cannot be greater than LR creation Date")//As per Rahul mail
                end
		if lr.shipper_id.in?([75194, 74278])
                  div = lr.additional_ref.try(:data).try(:[], "division").presence || lr.additional_ref.try(:data).try(:[], "Division")
                  event.errors.add(:base, "Division must be entered for Cummins") unless div.present?
                end
            elsif eventable.is_a?(Manifest)
                manifest = eventable
                return if dispatch_date.blank?
                trip_dispatch_validation(event, manifest)
            end
        end
        true
    end

    def trip_dispatch_validation(event, manifest)
      dispatch_date = event.occurred_at.to_date
      Rails.logger.info("Dispatch Validation: Manifest creation #{manifest.added_lrs.detect{ |lr| lr=lr.master_lr;(lr.events.where(event_type: Event::CONFIRMED).try(:first).try(:created_at).presence || lr.lr_date.presence || lr.created_at).to_date > dispatch_date }.present?}")
      if manifest.added_lrs.detect{ |lr| lr=lr.master_lr;(lr.events.where(event_type: Event::CONFIRMED).try(:first).try(:created_at).presence || lr.lr_date.presence || lr.created_at).to_date > dispatch_date }.present?
        event.errors.add(:base, "Dispatch date cannot be before LR creation date")
      end
      Rails.logger.info("Dispatch Validation: Manifest Invoice creation #{manifest.added_lrs.detect{ |lr| lr=lr.master_lr;lr.consignment_invoice.detect{|ci| ci.try(:invoice_date).present? && ci.try(:invoice_date) > (lr.events.where(event_type: Event::CONFIRMED).try(:first).try(:created_at).presence || lr.lr_date.presence || lr.created_at).to_date }.present? }.present?}")
      if manifest.added_lrs.detect{ |lr| lr=lr.master_lr;lr.consignment_invoice.detect{|ci| ci.try(:invoice_date).present? && ci.try(:invoice_date) > (lr.events.where(event_type: Event::CONFIRMED).try(:first).try(:created_at).presence || lr.lr_date.presence || lr.created_at).to_date }.present? }.present?
        #event.errors.add(:base, "Invoice Date cannot be greater than LR creation Date")
      end
      if manifest.added_lrs.detect{|lr| lr=lr.master_lr; lr.shipper_id.in?([75194, 74278]) && (lr.additional_ref.try(:data).try(:[], "division").presence || lr.additional_ref.try(:data).try(:[], "Division")).blank?}.present?
	 event.errors.add(:base, "Division must be entered for Cummins")
      end
    end
end
