class CreateDraftLrOnIndentBooking
   def create_draft_lr(event)
     Rails.logger.info "CreateDraftLrOnIndentBooking: create_draft_lr, event_id = #{event.id}, eventable_id = #{event.eventable.id}"
     eventable = event.eventable

     return unless eventable.system_request_type&.upcase == "CONSIGNMENT" && eventable.requestable.blank?
     return if eventable.blank? || eventable.is_ftl? || eventable.lrs.present? || eventable.request_creator.company_id != eventable.try(:booked_response).try(:service_provider_id)

     Lr.transaction do
       lr = Lr.build_lr_from_quote(eventable)
       lr.assign_attributes({should_generate_lr_number: false, draft_lr: true})
       lr.build_lr_contents
       lr.save!
       lr.create_or_update_transport_order_extension!({draft: true}) if !lr.transport_order_extension.try(:draft)
     end
   end
end
