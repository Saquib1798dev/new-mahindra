class NotificationMasterRecord < ActiveRecord::Base
  # stampable
  acts_as_list          :column => 'sequence_number'
  has_many              :event_master_records
  has_many              :event_notification_subscriptions
  validates_presence_of :name, :sequence_number

  def self.all_in_sorted_order
    all.sort_by(&:sequence_number)
  end

  def underscorized_name
    name.gsub('.', '').underscore
  end

  def subject_line(eventable, company_role_type)
    entity, event = name.split('.')
    if entity == 'Request'
      if event == 'Created' && company_role_type == EventNotificationSubscription::SERVICE_PROVIDER
        "Indent Created - #{entity}# #{eventable.reference_number}"
      elsif event == 'Booked'
        "Booking Confirmation - #{eventable.reference_number}"
      else
        "#{entity}# #{eventable.reference_number} - #{event.titleize}"
      end
    elsif entity == 'ApprovalTask'
      "#{entity}" "-Requested for Approval - (#{eventable.reference}) "
    elsif entity == 'Consignment'
      if event == 'ETAModified'
        "#{entity}# #{eventable.number} - ETA Modified"
      else
        "#{entity}# #{eventable.number} - #{event.titleize}"
      end
    elsif entity == 'RFPLane'
      if event == 'Sent'
        "Request for Quote on RFP #{eventable.request.proposal_request_header.reference}"
      elsif event == 'Accepted'
        "Quote on RFP #{eventable.request.proposal_request_header.reference} accepted"
      elsif event == 'Rejected'
        "Quote on RFP #{eventable.request.proposal_request_header.reference} rejected"
      end
    elsif entity == 'Manifest'
      "#{entity} #{eventable.number} - #{event.titleize}"
    elsif entity == 'Contract'
      "#{entity} #{eventable.name} - #{event.titleize}"
    elsif entity == 'Payment'
      "#{company_role_type == EventNotificationSubscription::SERVICE_PROVIDER ? 'Receipt' : 'Payment'}: #{eventable.shipx_payment_reference.presence || eventable.id}#{[eventable.payment_entity_detail]} #{event}"
    elsif entity == 'Challan'
        "#{entity} #{event} [#{eventable.id}]"
    elsif entity == "Invoice"
       if eventable.number.present?
        "Invoice #{event} - #{eventable.number}"
      else
        "Invoice #{event} - #{eventable.shipx_reference}"
      end
    elsif entity == "Facility"
      "#{entity} #{eventable.name} - #{event.titleize}" 
    elsif entity == "Company"
      "#{entity} #{eventable.name} - #{event.titleize}"
    elsif entity == "ProvisionHeader"
      "#{entity} #{eventable.id} - #{event.titleize}" 
    elsif entity == "FileUpload"
      "#{entity} (#{eventable.document_file_name}) - #{event.titleize}"
    elsif entity == "Vehicle"
      "#{entity} #{eventable.registration_number} - #{event.titleize}"
    elsif entity == "VehicleOrder"
      "#{entity}# #{eventable.number} - #{event.titleize}"
    elsif entity == "PaymentAccount"
      "Payment Account #{eventable.account_name}(Acc no: #{eventable.account_number}) - #{event.titleize}"
    elsif entity == "Task"
      "Task #{eventable.task_type_name} - #{event.titleize}"
    elsif entity == "Customer"
      "#{entity} #{eventable.name} - #{event.titleize}"
    elsif entity == "User"
      "#{entity} #{eventable.name} - #{event.titleize}"
    elsif entity == "Attachment"
      "#{entity} #{eventable.document_type} - #{event.titleize}"
    elsif entity == "Pod"
      "#{entity} for #{eventable.shipx_reference} - #{event.titleize}"
    end
  end

  def template_base_name(company_role_type)
    company_type = EventNotificationSubscription.company_type(company_role_type)
    "#{company_type}_#{underscorized_name}"
  end

end

# == Schema Information
#
# Table name: notification_master_records
#
#  id              :integer          not null, primary key
#  name            :string(100)
#  sequence_number :integer
#  category        :string(50)
#  creator_id      :integer
#  updater_id      :integer
#  created_at      :datetime
#  updated_at      :datetime
#
# Indexes
#
#  index_notification_master_records_on_id  (id)
#
