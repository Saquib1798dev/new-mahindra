class Ct::Document < ActiveRecord::Base
  FILE_UPLOAD_PATH = 'public/documents'
  SHEET_FIELDS = ['event_type', 'task_type', 'task_id', 'sub_task_id', 'service_provider_id', 'service_provider_name', 'actual_service_provider_id', 'actual_service_provider_name', 'trip_number', 'consignment_number', 'shipper_name', 'driver_name', 'driver_mobile', 'vehicle_registration_number', 'event_date', 'event_location', 'delivered_with_exception', 'delivered_to', 'notes']

  belongs_to :operator, class_name: 'User'
  has_attached_file :sheet

  def content
    contents_array = []
    book = Spreadsheet.open File.join(Ct::Document::FILE_UPLOAD_PATH, @sheet_file_name)
    sheet = book.worksheet(0)
    sheet.each 1 do |row|
      contents_array << Hash[Ct::Document::SHEET_FIELDS.zip(row)]
    end
    contents_array
  end

  def sync_content
    content.each do |t|
      if t['trip_number'].present?
        trip = TripOrder.where(number: t['trip_number'])
        trip.update_attributes(delivered_at: t['event_location'], delivered_at_location: t['event_location'], delivered_to_contact_name: t['delivered_to'], notes: t['notes'])
      end
      if t['consignment_number'].present?
        lr = Lr.where(number: t['consignment_number'])
        lr.update_attributes(delivered_at: t['event_location'], delivered_at_location: t['event_location'], delivered_to_contact_name: t['delivered_to'], notes: t['notes'])
      end
      task = Ct::SubTask.find(t['sub_task_id']) || Ct::Task.find(t['task_id'])
      task.close!
    end
  end
end

# == Schema Information
#
# Table name: ct_documents
#
#  id                 :integer          not null, primary key
#  operator_id        :integer
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  sheet_file_name    :string(255)
#  sheet_content_type :string(255)
#  sheet_file_size    :integer
#  sheet_updated_at   :datetime
#
